metadata name = 'Episode 7: associate the Episode 6 events and syslog rule'
metadata description = 'Assigns only the two built-in association policies to the Episode 6 workload RG.'

@allowed(['Default', 'DoNotEnforce'])
param enforcementMode string = 'DoNotEnforce'

@description('Approved AMA-supported Windows image resource IDs matching the VM imageReference.id.')
param listOfWindowsImageIdToInclude string[] = []

@description('Approved AMA-supported Linux image resource IDs matching the VM imageReference.id.')
param listOfLinuxImageIdToInclude string[] = []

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
      scopeToSupportedImages: { value: true }
      listOfWindowsImageIdToInclude: { value: listOfWindowsImageIdToInclude }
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
      scopeToSupportedImages: { value: true }
      listOfLinuxImageIdToInclude: { value: listOfLinuxImageIdToInclude }
    }
    managedIdentities: { systemAssigned: true }
    resourceSelectors: vmOnly
    enforcementMode: enforcementMode
    location: resourceGroup().location
    enableTelemetry: false
  }
}

var policyPrincipalIds = [windows.outputs.systemAssignedMIPrincipalId!, linux.outputs.systemAssignedMIPrincipalId!]

// These principals deploy DCR associations, not AMA or an identity on the VM.
// A nested deployment receives the policy outputs before computing the grant names.
module workloadAccess 'modules/workload-access.bicep' = {
  name: 'ep07-workload-access'
  params: {
    principalIds: policyPrincipalIds
  }
}

module ruleAccess 'modules/dcr-read.bicep' = {
  name: 'ep07-dcr-read'
  scope: resourceGroup(ruleResourceGroup)
  params: {
    principalIds: policyPrincipalIds
  }
}

output ruleId string = rule.id
