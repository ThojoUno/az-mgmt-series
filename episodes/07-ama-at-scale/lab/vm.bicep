metadata name = 'Episode 7 lab: one ordinary VM'
metadata description = 'Deploys a single VM with no identity, no agent and no rule association. Policy is meant to add those.'

@description('Used for the resource name and the computer name.')
@maxLength(15)
param vmName string

@allowed(['Windows', 'Linux'])
param osType string

param location string = resourceGroup().location
param vmSize string = 'Standard_B2as_v2'
@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object = {
  Purpose: 'az-mgmt-series'
  Episode: '07'
}

var images = {
  Windows: {
    publisher: 'MicrosoftWindowsServer'
    offer: 'WindowsServer'
    sku: '2025-datacenter-azure-edition'
    version: 'latest'
  }
  Linux: {
    publisher: 'Canonical'
    offer: 'ubuntu-24_04-lts'
    sku: 'server'
    version: 'latest'
  }
}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2025-05-01' existing = {
  name: 'vnet-ep07/snet-vms'
}

// Look at what's missing: no managed identity, no monitoring agent, no data collection rule.
module vm 'br/public:avm/res/compute/virtual-machine:0.22.2' = {
  name: 'vm-${vmName}'
  params: {
    name: vmName
    computerName: vmName
    location: location
    tags: tags
    osType: osType
    vmSize: vmSize
    availabilityZone: -1
    encryptionAtHost: false
    adminUsername: adminUsername
    adminPassword: adminPassword
    imageReference: images[osType]
    osDisk: {
      diskSizeGB: 128
      managedDisk: { storageAccountType: 'StandardSSD_LRS' }
    }
    nicConfigurations: [
      {
        nicSuffix: '-nic'
        enableAcceleratedNetworking: false
        ipConfigurations: [{ name: 'ipconfig1', subnetResourceId: subnet.id }]
      }
    ]
  }
}
