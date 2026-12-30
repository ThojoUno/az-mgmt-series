metadata description = 'One lab VM. It leaves the patch settings at their defaults, so any change to them comes from policy.'

param name string
param location string
param osType 'Windows' | 'Linux'
param windowsImageVersion string = 'latest'
param vmSize string
param subnetResourceId string

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object

var images = {
  Windows: {
    publisher: 'MicrosoftWindowsServer'
    offer: 'WindowsServer'
    sku: '2022-datacenter-g2'
    version: windowsImageVersion
  }
  Linux: {
    publisher: 'Canonical'
    offer: 'ubuntu-24_04-lts'
    sku: 'server'
    version: 'latest'
  }
}

module vm 'br/public:avm/res/compute/virtual-machine:0.22.2' = {
  name: '${name}-vm'
  params: {
    name: name
    computerName: name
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
      diskSizeGB: osType == 'Windows' ? 128 : 64
      managedDisk: { storageAccountType: 'StandardSSD_LRS' }
    }
    nicConfigurations: [
      {
        nicSuffix: '-nic'
        enableAcceleratedNetworking: false
        ipConfigurations: [{ name: 'ipconfig1', subnetResourceId: subnetResourceId }]
      }
    ]
  }
}
