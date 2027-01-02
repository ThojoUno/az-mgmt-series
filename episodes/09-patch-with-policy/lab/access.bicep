metadata name = 'Episode 9 lab: patch policy access'
metadata description = 'Stage 2: preview and grant Contributor at the workload resource group to the existing Episode 9 policy identities.'

targetScope = 'resourceGroup'

@description('Object ID of the system-assigned identity on ep09-patch-dev in the target resource group.')
@minLength(36)
@maxLength(36)
param devPrincipalId string

@description('Object ID of the system-assigned identity on ep09-patch-prod in the target resource group.')
@minLength(36)
@maxLength(36)
param prodPrincipalId string

var contributorRoleId = '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c'
var principals = [
  { ring: 'dev', principalId: devPrincipalId }
  { ring: 'prod', principalId: prodPrincipalId }
]

module ringAccess 'modules/ring-access.bicep' = [for principal in principals: {
  name: 'ep09-access-${principal.ring}-${uniqueString(deployment().name)}'
  params: {
    principalId: principal.principalId
    roleDefinitionId: contributorRoleId
  }
}]
