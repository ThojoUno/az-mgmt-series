metadata name = 'Episode 7 lab: foundation'
metadata description = 'Workspace, data collection rules, network and the two managed identities. No VMs and no policy yet.'

targetScope = 'subscription'

@description('Region for everything in the lab. A data collection rule must be in the same region as its workspace.')
param location string = deployment().location

param resourceGroupName string = 'rg-ep07-ama-policy'
param tags object = {}

// The roles the Azure landing zone accelerator grants to its own VM monitoring assignment.
// They're granted on the subscription because the built-in identity policy runs a subscription-level deployment.
var policyRoles = {
  reader: 'acdd72a7-3385-48ef-bd42-f606fba81ae7'
  vmContributor: '9980e02c-c2be-4d73-94e8-173b1dc7cf3c'
  managedIdentityOperator: 'f1a07417-d97a-45cb-824c-7a7467783830'
  monitoringContributor: '749f88d5-cbae-40b8-bcfc-e573ddc772fa'
  logAnalyticsContributor: '92aaf0da-9dab-42b6-94a3-d43ce8d16293'
}

resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module foundation 'modules/foundation.bicep' = {
  name: 'ep07-foundation'
  scope: rg
  params: {
    location: location
    tags: tags
  }
}

module policyRoleAssignments 'br/public:avm/res/authorization/role-assignment/sub-scope:0.1.1' = [
  for role in items(policyRoles): {
    name: 'ep07-${role.key}'
    params: {
      principalId: foundation.outputs.policyIdentityPrincipalId
      principalType: 'ServicePrincipal'
      roleDefinitionIdOrName: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', role.value)
      location: location
    }
  }
]

output workspaceId string = foundation.outputs.workspaceId
output policyIdentityPrincipalId string = foundation.outputs.policyIdentityPrincipalId
