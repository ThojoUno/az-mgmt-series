metadata description = 'A subnet with outbound access only, so that the VMs can reach their update sources.'

param location string
param tags object

resource natIp 'Microsoft.Network/publicIPAddresses@2025-05-01' = {
  name: 'pip-ep09-nat'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource nat 'Microsoft.Network/natGateways@2025-05-01' = {
  name: 'ng-ep09'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIpAddresses: [{ id: natIp.id }] }
}

resource nsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-ep09'
  location: location
  tags: tags
}

resource vnet 'Microsoft.Network/virtualNetworks@2025-05-01' = {
  name: 'vnet-ep09'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.90.0.0/24'] }
    subnets: [
      {
        name: 'snet-vms'
        properties: {
          addressPrefix: '10.90.0.0/26'
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: nsg.id }
        }
      }
    ]
  }
}

output subnetResourceId string = '${vnet.id}/subnets/snet-vms'
