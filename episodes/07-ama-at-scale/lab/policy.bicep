metadata name = 'Episode 7 lab: policy'
metadata description = 'Three assignments that give every VM in this resource group an identity, an agent and its rules.'

param location string = resourceGroup().location

@description('DoNotEnforce reports compliance and changes nothing by itself. Default also acts on new and updated VMs.')
@allowed(['Default', 'DoNotEnforce'])
param enforcementMode string = 'Default'

resource agentIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
  name: 'id-ep07-agent'
}

resource policyIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
  name: 'id-ep07-policy'
}

resource performanceRule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  name: 'dcr-ep07-performance'
}

resource windowsEventsRule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  name: 'dcr-ep07-windows-events'
}

resource linuxSyslogRule 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
  name: 'dcr-ep07-linux-syslog'
}

// --- 1. Identity, agent and the performance rule ----------------------------------------
// Built-in initiative "Enable Azure Monitor for VMs with Azure Monitoring Agent(AMA)".
// This is the same one the Azure landing zone accelerator assigns.

module agent 'br/public:avm/res/authorization/policy-assignment/rg-scope:0.1.0' = {
  name: 'ep07-agent'
  params: {
    name: 'ep07-agent'
    displayName: 'Episode 7: agent, identity and performance rule'
    policyDefinitionId: '/providers/Microsoft.Authorization/policySetDefinitions/924bfe3a-762f-40e7-86dd-5c8b95eb09e6'
    parameters: {
      dcrResourceId: { value: performanceRule.id }
      // Use our identity instead of letting the policy create one per subscription and region.
      bringYourOwnUserAssignedManagedIdentity: { value: true }
      // False means one central identity, passed by resource ID. True makes the policy put a delete lock on it.
      restrictBringYourOwnUserAssignedIdentityToSubscription: { value: false }
      userAssignedIdentityResourceId: { value: agentIdentity.id }
      // False covers custom images too, and matches the accelerator.
      scopeToSupportedImages: { value: false }
    }
    managedIdentities: { userAssignedResourceId: policyIdentity.id }
    enforcementMode: enforcementMode
    location: location
  }
}

// --- 2 and 3. One extra rule each for Windows and Linux ----------------------------------
// The initiative takes a single rule. To add another, assign the association policy by itself.

module windowsEvents 'br/public:avm/res/authorization/policy-assignment/rg-scope:0.1.0' = {
  name: 'ep07-windows-events'
  params: {
    name: 'ep07-windows-events'
    displayName: 'Episode 7: Windows event rule'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/eab1f514-22e3-42e3-9a1f-e1dc9199355c'
    parameters: {
      dcrResourceId: { value: windowsEventsRule.id }
      scopeToSupportedImages: { value: false }
    }
    managedIdentities: { userAssignedResourceId: policyIdentity.id }
    enforcementMode: enforcementMode
    location: location
  }
}

module linuxSyslog 'br/public:avm/res/authorization/policy-assignment/rg-scope:0.1.0' = {
  name: 'ep07-linux-syslog'
  params: {
    name: 'ep07-linux-syslog'
    displayName: 'Episode 7: Linux syslog rule'
    policyDefinitionId: '/providers/Microsoft.Authorization/policyDefinitions/2ea82cdd-f2e8-4500-af75-67a2e084ca74'
    parameters: {
      dcrResourceId: { value: linuxSyslogRule.id }
      scopeToSupportedImages: { value: false }
    }
    managedIdentities: { userAssignedResourceId: policyIdentity.id }
    enforcementMode: enforcementMode
    location: location
  }
}
