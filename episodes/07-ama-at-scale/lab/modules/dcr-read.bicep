param principalIds string[]

var readerRoleId = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'acdd72a7-3385-48ef-bd42-f606fba81ae7')

resource rule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  name: 'dcr-ep06-events'
}

resource ruleReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for principalId in principalIds: {
  name: guid(rule.id, readerRoleId, principalId)
  scope: rule
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: readerRoleId
  }
}]
