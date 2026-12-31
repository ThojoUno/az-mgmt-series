// No agent, identity, rule or association here on purpose: the landing zone's policies add them.
param location string
param vmSize string

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object

var machines = [
  {
    name: 'vm-ep06-win'
    computerName: 'ep06-win'
    osType: 'Windows'
    imageReference: {
      publisher: 'MicrosoftWindowsServer'
      offer: 'WindowsServer'
      sku: '2025-datacenter-azure-edition'
      version: 'latest'
    }
  }
  {
    name: 'vm-ep06-linux'
    computerName: 'ep06-linux'
    osType: 'Linux'
    imageReference: {
      publisher: 'Canonical'
      offer: 'ubuntu-24_04-lts'
      sku: 'server'
      version: 'latest'
    }
  }
]

// --- Network: outbound only, through a NAT gateway -------------------------------------

resource natIp 'Microsoft.Network/publicIPAddresses@2025-05-01' = {
  name: 'pip-ep06-nat'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource nat 'Microsoft.Network/natGateways@2025-05-01' = {
  name: 'ng-ep06'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIpAddresses: [{ id: natIp.id }] }
}

resource nsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-ep06'
  location: location
  tags: tags
}

resource vnet 'Microsoft.Network/virtualNetworks@2025-05-01' = {
  name: 'vnet-ep06'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.60.0.0/24'] }
    subnets: [
      {
        name: 'snet-vms'
        properties: {
          addressPrefix: '10.60.0.0/26'
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: nsg.id }
        }
      }
    ]
  }
}

// --- Virtual machines ------------------------------------------------------------------

module vms 'br/public:avm/res/compute/virtual-machine:0.22.2' = [
  for machine in machines: {
    name: machine.name
    params: {
      name: machine.name
      computerName: machine.computerName
      location: location
      tags: tags
      osType: machine.osType
      vmSize: vmSize
      availabilityZone: -1
      encryptionAtHost: false
      adminUsername: adminUsername
      adminPassword: adminPassword
      imageReference: machine.imageReference
      osDisk: {
        diskSizeGB: 128
        managedDisk: { storageAccountType: 'StandardSSD_LRS' }
      }
      nicConfigurations: [
        {
          nicSuffix: '-nic'
          enableAcceleratedNetworking: false
          ipConfigurations: [{ name: 'ipconfig1', subnetResourceId: vnet.properties.subnets[0].id }]
        }
      ]
    }
  }
]
