metadata description = 'Links existing VMs to one rule. Each association is one machine and one rule.'

param vmNames string[]
param dataCollectionRuleId string

resource vms 'Microsoft.Compute/virtualMachines@2025-04-01' existing = [for name in vmNames: { name: name }]

resource links 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
  for (name, i) in vmNames: {
    scope: vms[i]
    name: 'dcra-ep06-events'
    properties: { dataCollectionRuleId: dataCollectionRuleId }
  }
]
