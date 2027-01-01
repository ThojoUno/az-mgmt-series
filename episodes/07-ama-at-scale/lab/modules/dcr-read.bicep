param windowsPrincipalId string
param linuxPrincipalId string

resource rule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  name: 'dcr-ep06-events'
}

var principals = [windowsPrincipalId, linuxPrincipalId]

resource ruleReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for (policyName, i) in [
  'ep07-windows-events'
  'ep07-linux-syslog'
]: {
  name: guid(rule.id, policyName, 'Reader')
  scope: rule
  properties: {
    principalId: principals[i]
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'acdd72a7-3385-48ef-bd42-f606fba81ae7')
  }
}]
