param location string
param tags object

// --- Two identities, two jobs -----------------------------------------------------------

// Goes on every VM. The agent signs in with it to fetch its rules.
module agentIdentity 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = {
  name: 'agent-identity'
  params: {
    name: 'id-ep07-agent'
    location: location
    tags: tags
  }
}

// Never goes on a VM. Azure Policy uses it to install and connect things.
module policyIdentity 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = {
  name: 'policy-identity'
  params: {
    name: 'id-ep07-policy'
    location: location
    tags: tags
  }
}

// --- Workspace and rules ----------------------------------------------------------------

module workspace 'br/public:avm/res/operational-insights/workspace:0.16.2' = {
  name: 'workspace'
  params: {
    name: 'log-ep07'
    location: location
    dataRetention: 30
    dailyQuotaGb: '1'
    tags: tags
  }
}

module rules 'rules.bicep' = {
  name: 'rules'
  params: {
    location: location
    workspaceResourceId: workspace.outputs.resourceId
    tags: tags
  }
}

// --- Network: outbound only, through a NAT gateway --------------------------------------

resource natIp 'Microsoft.Network/publicIPAddresses@2025-05-01' = {
  name: 'pip-ep07-nat'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource nat 'Microsoft.Network/natGateways@2025-05-01' = {
  name: 'ng-ep07'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIpAddresses: [{ id: natIp.id }] }
}

resource nsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-ep07'
  location: location
  tags: tags
}

resource vnet 'Microsoft.Network/virtualNetworks@2025-05-01' = {
  name: 'vnet-ep07'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.70.0.0/24'] }
    subnets: [
      {
        name: 'snet-vms'
        properties: {
          addressPrefix: '10.70.0.0/26'
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: nsg.id }
        }
      }
    ]
  }
}

output workspaceId string = workspace.outputs.logAnalyticsWorkspaceId
output policyIdentityPrincipalId string = policyIdentity.outputs.principalId
