metadata description = 'Patch rings, onboarding policies and failure alerts for one subscription.'

targetScope = 'subscription'

import { patchRingType } from 'types.bicep'

param location string
param workloadName string
param patchRings patchRingType[]
param alertEmailAddresses string[]
param tags object

@allowed(['Default', 'DoNotEnforce'])
param policyEnforcementMode string

param enablePendingUpdatesAlert bool
param enableTelemetry bool

var resourceGroupName = 'rg-aum-${workloadName}'
var suffix = uniqueString(deployment().name)

// The policy deployment changes VM patch settings, which needs Contributor. This is the role the built-in policy asks for.
var contributorRoleId = '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c'
var schedulePolicyId = '/providers/Microsoft.Authorization/policyDefinitions/ba0df93e-e4ac-479a-aac2-134bbae39a1a'

var failureAlerts = [
  {
    name: 'alert-aum-${workloadName}-assessment-failed'
    description: 'At least one machine failed its update assessment in the last day.'
    severity: 2
    query: loadTextContent('../queries/assessment-failures.kql')
  }
  {
    name: 'alert-aum-${workloadName}-installation-failed'
    description: 'At least one machine failed to install updates in the last day.'
    severity: 1
    query: loadTextContent('../queries/installation-failures.kql')
  }
]
var pendingAlerts = [
  {
    name: 'alert-aum-${workloadName}-updates-pending'
    description: 'At least one machine is missing security or critical updates.'
    severity: 3
    query: loadTextContent('../queries/pending-updates.kql')
  }
]
var alerts = enablePendingUpdatesAlert ? concat(failureAlerts, pendingAlerts) : failureAlerts

module rg 'br/public:avm/res/resources/resource-group:0.4.4' = {
  name: 'rg-${suffix}'
  params: {
    name: resourceGroupName
    location: location
    tags: tags
    enableTelemetry: enableTelemetry
  }
}

module maintenanceConfigurations 'br/public:avm/res/maintenance/maintenance-configuration:0.4.0' = [
  for ring in patchRings: {
    name: 'mc-${ring.name}-${suffix}'
    scope: resourceGroup(resourceGroupName)
    dependsOn: [rg]
    params: {
      name: 'mc-${workloadName}-${ring.name}'
      location: location
      tags: tags
      maintenanceScope: 'InGuestPatch'
      visibility: 'Custom'
      extensionProperties: { InGuestPatchMode: 'User' }
      maintenanceWindow: {
        startDateTime: ring.startDateTime
        duration: ring.duration
        timeZone: ring.timeZone
        recurEvery: ring.recurEvery
      }
      installPatches: union(
        { rebootSetting: ring.rebootSetting },
        contains(ring.operatingSystems, 'Windows')
          ? {
              windowsParameters: {
                classificationsToInclude: ring.?windowsClassifications ?? ['Critical', 'Security', 'UpdateRollup']
              }
            }
          : {},
        contains(ring.operatingSystems, 'Linux')
          ? { linuxParameters: { classificationsToInclude: ring.?linuxClassifications ?? ['Critical', 'Security'] } }
          : {}
      )
      enableTelemetry: enableTelemetry
    }
  }
]

// Attaches Azure VMs and Arc servers to the ring, and sets the VM patch mode that scheduled patching needs.
module ringAssignments 'br/public:avm/res/authorization/policy-assignment/sub-scope:0.1.0' = [
  for (ring, i) in patchRings: {
    name: 'policy-${ring.name}-${suffix}'
    params: {
      name: 'aum-ring-${ring.name}'
      displayName: 'Patch ring ${ring.name}: ${ring.recurEvery}'
      policyDefinitionId: schedulePolicyId
      parameters: {
        maintenanceConfigurationResourceId: { value: maintenanceConfigurations[i].outputs.resourceId }
        operatingSystemTypes: { value: ring.operatingSystems }
        tagValues: { value: ring.?machineTags ?? [] }
        tagOperator: { value: ring.?tagOperator ?? 'Any' }
      }
      roleDefinitionIds: [contributorRoleId]
      managedIdentities: { systemAssigned: true }
      enforcementMode: policyEnforcementMode
      location: location
      enableTelemetry: enableTelemetry
    }
  }
]

// Alerts on Azure Resource Graph data run as this identity, so it can only see what it can read.
module alertIdentity 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = {
  name: 'id-${suffix}'
  scope: resourceGroup(resourceGroupName)
  dependsOn: [rg]
  params: {
    name: 'id-aum-${workloadName}-alerts'
    location: location
    tags: tags
    enableTelemetry: enableTelemetry
  }
}

module alertIdentityReader 'br/public:avm/res/authorization/role-assignment/sub-scope:0.1.1' = {
  name: 'reader-${suffix}'
  params: {
    principalId: alertIdentity.outputs.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionIdOrName: 'Reader'
    location: location
    enableTelemetry: enableTelemetry
  }
}

module actionGroup 'br/public:avm/res/insights/action-group:0.8.0' = {
  name: 'ag-${suffix}'
  scope: resourceGroup(resourceGroupName)
  dependsOn: [rg]
  params: {
    name: 'ag-aum-${workloadName}'
    groupShortName: 'aum-patching'
    emailReceivers: [
      for address in alertEmailAddresses: {
        name: 'email-${uniqueString(address)}'
        emailAddress: address
        useCommonAlertSchema: true
      }
    ]
    tags: tags
    enableTelemetry: enableTelemetry
  }
}

// Each rule calls the action group directly. A subscription-wide alert processing rule
// would also add it to every other alert, including those from Azure Monitor Baseline Alerts.
module alertRules 'br/public:avm/res/insights/scheduled-query-rule:0.6.1' = [
  for alert in alerts: {
    name: '${take(alert.name, 48)}-${suffix}'
    scope: resourceGroup(resourceGroupName)
    dependsOn: [alertIdentityReader]
    params: {
      name: alert.name
      alertDisplayName: alert.name
      alertDescription: alert.description
      location: location
      tags: tags
      severity: alert.severity
      scopes: [subscription().id]
      evaluationFrequency: 'PT6H'
      windowSize: 'PT6H'
      autoMitigate: true
      managedIdentities: { userAssignedResourceIds: [alertIdentity.outputs.resourceId] }
      criterias: {
        allOf: [
          {
            query: alert.query
            timeAggregation: 'Count'
            operator: 'GreaterThan'
            threshold: 0
            failingPeriods: {
              numberOfEvaluationPeriods: 1
              minFailingPeriodsToAlert: 1
            }
          }
        ]
      }
      actions: { actionGroupResourceIds: [actionGroup.outputs.resourceId] }
      enableTelemetry: enableTelemetry
    }
  }
]

output policyAssignmentNames string[] = [for ring in patchRings: 'aum-ring-${ring.name}']
