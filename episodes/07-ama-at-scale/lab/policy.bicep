metadata name = 'Episode 7: associate the Episode 6 events and syslog rule'
metadata description = 'Assigns only the two built-in association policies to the Episode 6 workload RG.'

@allowed(['Default', 'DoNotEnforce'])
param enforcementMode string = 'DoNotEnforce'

var ruleResourceGroup = 'rg-ep06-events-rule'
var vmOnly = [
  {
    name: 'AzureVirtualMachinesOnly'
    selectors: [{ kind: 'resourceType', in: ['Microsoft.Compute/virtualMachines'] }]
  }
]

resource rule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  scope: resourceGroup(ruleResourceGroup)
  name: 'dcr-ep06-events'
}

module windows 'br/public:avm/res/authorization/policy-assignment/rg-scope:0.1.0' = {
  name: 'ep07-windows-events'
  params: {
    name: 'ep07-windows-events'
    displayName: 'Episode 7: associate the existing events DCR to Windows VMs'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/eab1f514-22e3-42e3-9a1f-e1dc9199355c'
    parameters: {
      dcrResourceId: { value: rule.id }
    }
    managedIdentities: { systemAssigned: true }
    resourceSelectors: vmOnly
    enforcementMode: enforcementMode
    location: resourceGroup().location
    enableTelemetry: false
  }
}

module linux 'br/public:avm/res/authorization/policy-assignment/rg-scope:0.1.0' = {
  name: 'ep07-linux-syslog'
  params: {
    name: 'ep07-linux-syslog'
    displayName: 'Episode 7: associate the existing events DCR to Linux VMs'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/2ea82cdd-f2e8-4500-af75-67a2e084ca74'
    parameters: {
      dcrResourceId: { value: rule.id }
    }
    managedIdentities: { systemAssigned: true }
    resourceSelectors: vmOnly
    enforcementMode: enforcementMode
    location: resourceGroup().location
    enableTelemetry: false
  }
}

var principals = [windows.outputs.?systemAssignedMIPrincipalId, linux.outputs.?systemAssignedMIPrincipalId]

// These principals deploy DCR associations, not AMA or an identity on the VM.
resource monitoringAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for (policyName, i) in [
  'ep07-windows-events'
  'ep07-linux-syslog'
]: {
  name: guid(resourceGroup().id, policyName, 'Monitoring Contributor')
  properties: {
    principalId: principals[i]!
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '749f88d5-cbae-40b8-bcfc-e573ddc772fa')
  }
}]

module ruleAccess 'modules/dcr-read.bicep' = {
  name: 'ep07-dcr-read'
  scope: resourceGroup(ruleResourceGroup)
  params: {
    windowsPrincipalId: windows.outputs.systemAssignedMIPrincipalId!
    linuxPrincipalId: linux.outputs.systemAssignedMIPrincipalId!
  }
}

output ruleId string = rule.id
