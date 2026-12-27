param location string
param vmSize string

@secure()
param adminUsername string

@secure()
param adminPassword string

param updateRing string
param tags object

// The landing zone denies subnets without a network security group.
module nsg 'br/public:avm/res/network/network-security-group:0.5.4' = {
  name: 'nsg'
  params: {
    name: 'nsg-ep01'
    location: location
    tags: tags
  }
}

// Outbound only: the agent needs to reach Azure Monitor, and nothing needs to reach the VM.
module nat 'br/public:avm/res/network/nat-gateway:2.1.1' = {
  name: 'nat'
  params: {
    name: 'ng-ep01'
    location: location
    availabilityZone: -1
    publicIPAddresses: [{ name: 'pip-ep01-nat' }]
    tags: tags
  }
}

module vnet 'br/public:avm/res/network/virtual-network:0.11.0' = {
  name: 'vnet'
  params: {
    name: 'vnet-ep01'
    location: location
    addressPrefixes: ['10.61.0.0/24']
    subnets: [
      {
        name: 'snet-vms'
        addressPrefix: '10.61.0.0/26'
        defaultOutboundAccess: false
        natGatewayResourceId: nat.outputs.resourceId
        networkSecurityGroupResourceId: nsg.outputs.resourceId
      }
    ]
    tags: tags
  }
}

// No agent, no identity, no patch schedule and no alerts. Policy adds those.
module vm 'br/public:avm/res/compute/virtual-machine:0.23.0' = {
  name: 'vm'
  params: {
    name: 'vm-ep01-app'
    computerName: 'ep01-app'
    location: location
    osType: 'Windows'
    vmSize: vmSize
    availabilityZone: -1
    encryptionAtHost: false
    adminUsername: adminUsername
    adminPassword: adminPassword
    imageReference: {
      publisher: 'MicrosoftWindowsServer'
      offer: 'WindowsServer'
      sku: '2025-datacenter-azure-edition'
      version: 'latest'
    }
    osDisk: {
      diskSizeGB: 128
      managedDisk: { storageAccountType: 'StandardSSD_LRS' }
    }
    nicConfigurations: [
      {
        nicSuffix: '-nic'
        enableAcceleratedNetworking: false
        ipConfigurations: [{ name: 'ipconfig1', subnetResourceId: vnet.outputs.subnetResourceIds[0] }]
      }
    ]
    // On by default in this module. Off here so the extensions list starts empty.
    extensionAntiMalwareConfig: { enabled: false }
    tags: union(tags, { UpdateRing: updateRing })
  }
}
