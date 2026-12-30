metadata name = 'Episode 0 lab: platform'
metadata description = 'Three management groups and two policies. One of them only allows resource types that are free to have.'

targetScope = 'managementGroup'

@description('Region for the deployment records.')
param location string = deployment().location

@description('Top management group of the lab. The other two add a suffix to it.')
param rootGroupName string = 'mg-zero'

@description('Start with Audit, which only reports. Deny blocks new resources, and changes to existing ones that are not on the list.')
@allowed(['Audit', 'Deny'])
param policyEffect string = 'Audit'

param allowedLocations string[]

// None of these has a fixed charge. A type being free does NOT mean its usage is:
// a workspace bills by the GB, so main.bicep also gives it a daily cap.
var freeResourceTypes = [
  'Microsoft.Insights/actionGroups'
  'Microsoft.Insights/activityLogAlerts'
  'Microsoft.Insights/dataCollectionRules'
  'Microsoft.Maintenance/maintenanceConfigurations'
  'Microsoft.ManagedIdentity/userAssignedIdentities'
  'Microsoft.Network/networkSecurityGroups'
  'Microsoft.Network/networkWatchers' // Azure can create one by itself when you add a virtual network
  'Microsoft.Network/routeTables'
  'Microsoft.Network/virtualNetworks'
  'Microsoft.OperationalInsights/workspaces'
  'Microsoft.Resources/deployments'
]

var policies = [
  {
    name: 'zero-allowed-types'
    displayName: 'Zero: only free resource types'
    definitionId: 'a08ec900-254a-4555-9bf5-e42af04b5c5c' // Built-in: Allowed resource types
    parameters: { listOfResourceTypesAllowed: { value: freeResourceTypes }, effect: { value: policyEffect } }
    message: 'This resource type is not on the $0 list.'
  }
  {
    name: 'zero-allowed-locations'
    displayName: 'Zero: only approved regions'
    definitionId: 'e56962a6-4747-49cd-b67b-bf8b01975c4c' // Built-in: Allowed locations
    parameters: { listOfAllowedLocations: { value: allowedLocations }, effect: { value: policyEffect } }
    message: 'This region is not approved.'
  }
]

module rootGroup 'br/public:avm/res/management/management-group:0.2.0' = {
  name: 'ep00-${rootGroupName}'
  params: { name: rootGroupName, displayName: 'Zero-dollar landing zone', location: location }
}

module childGroups 'br/public:avm/res/management/management-group:0.2.0' = [
  for child in ['platform', 'landingzones']: {
    name: 'ep00-${rootGroupName}-${child}'
    params: {
      name: '${rootGroupName}-${child}'
      displayName: 'Zero: ${child}'
      parentId: rootGroup.outputs.name
      location: location
    }
  }
]

module assignments 'br/public:avm/res/authorization/policy-assignment/mg-scope:0.1.0' = [
  for policy in policies: {
    name: 'ep00-${policy.name}'
    scope: managementGroup(rootGroupName)
    dependsOn: [rootGroup]
    params: {
      name: policy.name
      displayName: policy.displayName
      policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/${policy.definitionId}'
      parameters: policy.parameters
      nonComplianceMessages: [{ message: policy.message }]
      managedIdentities: {} // Audit and Deny change nothing, so they don't need an identity
      location: location
    }
  }
]
