metadata name = 'Azure Update Manager accelerator'
metadata description = 'Governed patching for an Azure landing zone: assessment, patch rings and failure alerts.'

targetScope = 'managementGroup'

import { subscriptionConfigType } from 'modules/types.bicep'

@description('Region for the resources and policy identities.')
param location string = deployment().location

@description('Subscriptions to onboard, each with its own patch rings.')
param subscriptions subscriptionConfigType[]

@description('Assign the periodic assessment policies at this management group. Leave false on an Azure landing zone: ALZ already assigns Enable-AUM-CheckUpdates.')
param assignPeriodicAssessment bool = false

@description('DoNotEnforce reports what the policies would change without changing any machine.')
@allowed(['Default', 'DoNotEnforce'])
param policyEnforcementMode string = 'Default'

@description('Also alert when security or critical updates are waiting. Off by default because it fires every month between Patch Tuesday and the maintenance window.')
param enablePendingUpdatesAlert bool = false

@description('Send anonymous Azure Verified Modules usage data to Microsoft.')
param enableTelemetry bool = true

var contributorRoleId = '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c'
var arcResourceAdministratorRoleId = '/providers/Microsoft.Authorization/roleDefinitions/cd570a14-e51a-42ad-bac8-bafd67325302'

// Azure VMs and Arc servers use different policies, and each policy handles one OS per assignment.
var assessmentPolicies = [
  {
    name: 'aum-assess-vm-win'
    displayName: 'Assess updates daily: Azure VMs (Windows)'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/59efceea-0c96-497e-a4a1-4eb2290dac15'
    osType: 'Windows'
    roleDefinitionId: contributorRoleId
  }
  {
    name: 'aum-assess-vm-linux'
    displayName: 'Assess updates daily: Azure VMs (Linux)'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/59efceea-0c96-497e-a4a1-4eb2290dac15'
    osType: 'Linux'
    roleDefinitionId: contributorRoleId
  }
  {
    name: 'aum-assess-arc-win'
    displayName: 'Assess updates daily: Arc servers (Windows)'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/bfea026e-043f-4ff4-9d1b-bf301ca7ff46'
    osType: 'Windows'
    roleDefinitionId: arcResourceAdministratorRoleId
  }
  {
    name: 'aum-assess-arc-linux'
    displayName: 'Assess updates daily: Arc servers (Linux)'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/bfea026e-043f-4ff4-9d1b-bf301ca7ff46'
    osType: 'Linux'
    roleDefinitionId: arcResourceAdministratorRoleId
  }
]

module assessment 'br/public:avm/res/authorization/policy-assignment/mg-scope:0.1.0' = [
  for policy in assessmentPolicies: if (assignPeriodicAssessment) {
    name: '${policy.name}-${uniqueString(deployment().name)}'
    params: {
      name: policy.name
      displayName: policy.displayName
      policyDefinitionId: policy.policyDefinitionId
      parameters: {
        assessmentMode: { value: 'AutomaticByPlatform' }
        osType: { value: policy.osType }
      }
      roleDefinitionIds: [policy.roleDefinitionId]
      managedIdentities: { systemAssigned: true }
      enforcementMode: policyEnforcementMode
      location: location
      enableTelemetry: enableTelemetry
    }
  }
]

module patching 'modules/subscription.bicep' = [
  for sub in subscriptions: {
    name: 'aum-${sub.name}-${uniqueString(deployment().name)}'
    scope: subscription(sub.subscriptionId)
    params: {
      location: location
      workloadName: sub.name
      patchRings: sub.patchRings
      alertEmailAddresses: sub.alertEmailAddresses
      tags: sub.?tags ?? {}
      policyEnforcementMode: policyEnforcementMode
      enablePendingUpdatesAlert: enablePendingUpdatesAlert
      enableTelemetry: enableTelemetry
    }
  }
]

@description('Policy assignments to remediate, so that machines which already exist are onboarded too.')
output patchingAssignments array = [
  for (sub, i) in subscriptions: {
    subscriptionId: sub.subscriptionId
    assignmentNames: patching[i].outputs.policyAssignmentNames
  }
]
