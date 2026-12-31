metadata name = 'Episode 9 lab: new VM'
metadata description = 'A VM created after the policies, with nothing in this template about patching except its ring tag.'

param location string = resourceGroup().location
param vmSize string = 'Standard_B2as_v2'

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object = {}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2025-05-01' existing = {
  name: 'vnet-ep09/snet-vms'
}

module vm 'modules/vm.bicep' = {
  name: 'vm-ep09-new'
  params: {
    name: 'vm-ep09-new'
    location: location
    osType: 'Linux'
    vmSize: vmSize
    subnetResourceId: subnet.id
    adminUsername: adminUsername
    adminPassword: adminPassword
    tags: union(tags, { PatchRing: 'ep09-dev' })
  }
}
