metadata name = 'Episode 9 lab: patch scheduling'
metadata description = 'Adds opt-in maintenance schedules to the existing Episode 6 VM resource group. Assessment stays with ALZ.'

targetScope = 'resourceGroup'

@description('Azure region for the schedules and policy identities. Use the region of the Episode 6 VMs.')
param location string = resourceGroup().location

@description('Schedule start in Central time as yyyy-MM-dd HH:mm. Choose a future date and keep it unchanged across both deployments.')
@minLength(16)
@maxLength(16)
param startDateTime string

@description('Review compliance before enabling policy enforcement or starting any remediation.')
@allowed(['DoNotEnforce', 'Default'])
param policyEnforcementMode string = 'DoNotEnforce'

var rings = [
  { name: 'dev', recurEvery: 'Month Second Tuesday Offset1', duration: '03:00' }
  { name: 'prod', recurEvery: 'Month Third Tuesday Offset1', duration: '03:55' }
]
var schedulePolicyId = '/providers/Microsoft.Authorization/policyDefinitions/ba0df93e-e4ac-479a-aac2-134bbae39a1a'
var contributorRoleId = '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c'
var operatingSystems = ['Windows', 'Linux']
var suffix = uniqueString(deployment().name)

module schedules 'br/public:avm/res/maintenance/maintenance-configuration:0.4.0' = [
  for ring in rings: {
    name: 'ep09-schedule-${ring.name}-${suffix}'
    params: {
      name: 'mc-ep09-${ring.name}'
      location: location
      tags: { Purpose: 'az-mgmt-series', Episode: '09' }
      maintenanceScope: 'InGuestPatch'
      visibility: 'Custom'
      extensionProperties: { InGuestPatchMode: 'User' }
      maintenanceWindow: {
        startDateTime: startDateTime
        duration: ring.duration
        timeZone: 'Central Standard Time'
        recurEvery: ring.recurEvery
      }
      installPatches: {
        rebootSetting: 'IfRequired'
        windowsParameters: { classificationsToInclude: ['Critical', 'Security', 'UpdateRollup'] }
        linuxParameters: { classificationsToInclude: ['Critical', 'Security'] }
      }
      enableTelemetry: false
    }
  }
]

module ringAssignments 'br/public:avm/res/authorization/policy-assignment/rg-scope:0.1.0' = [
  for (ring, i) in rings: {
    name: 'ep09-policy-${ring.name}-${suffix}'
    params: {
      name: 'ep09-patch-${ring.name}'
      displayName: 'Episode 9 patch ring: ${ring.name}'
      policyDefinitionId: schedulePolicyId
      parameters: {
        maintenanceConfigurationResourceId: { value: schedules[i].outputs.resourceId }
        operatingSystemTypes: { value: operatingSystems }
        tagValues: { value: [{ key: 'PatchRing', value: 'ep09-${ring.name}' }] }
      }
      resourceSelectors: [
        {
          name: 'azure-vms-only'
          selectors: [{ kind: 'resourceType', in: ['Microsoft.Compute/virtualMachines'] }]
        }
      ]
      managedIdentities: { systemAssigned: true }
      enforcementMode: policyEnforcementMode
      location: location
      enableTelemetry: false
    }
  }
]

// Wait for each policy identity before using its principal ID in the grant name.
module ringAccess 'modules/ring-access.bicep' = [
  for (ring, i) in rings: {
    name: 'ep09-access-${ring.name}-${suffix}'
    params: {
      principalId: ringAssignments[i].outputs.systemAssignedMIPrincipalId!
      roleDefinitionId: contributorRoleId
    }
  }
]
