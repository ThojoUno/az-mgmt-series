metadata name = 'Episode 9 lab: machines'
metadata description = 'Three VMs that exist before patching is set up: one per ring, and one that nobody tagged.'

targetScope = 'subscription'

param location string = deployment().location
param resourceGroupName string = 'rg-ep09-patching'
param vmSize string = 'Standard_B2as_v2'

@description('Pick an older version so that the Windows VM has updates to install. The lab guide shows how to list them.')
param windowsImageVersion string = 'latest'

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object = {}

// The ring comes from this tag. Matching is case sensitive.
var machines = [
  { name: 'vm-ep09-win', osType: 'Windows', ring: 'ep09-demo' } // Patched during the lab
  { name: 'vm-ep09-app', osType: 'Linux', ring: 'ep09-dev' } // Joins dev. Used later for the failed assessment
  { name: 'vm-ep09-untagged', osType: 'Linux', ring: '' } // No ring, so nothing patches it
]

resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module network 'modules/network.bicep' = {
  name: 'ep09-network'
  scope: rg
  params: { location: location, tags: tags }
}

module vms 'modules/vm.bicep' = [
  for machine in machines: {
    name: machine.name
    scope: rg
    params: {
      name: machine.name
      location: location
      osType: machine.osType
      windowsImageVersion: windowsImageVersion
      vmSize: vmSize
      subnetResourceId: network.outputs.subnetResourceId
      adminUsername: adminUsername
      adminPassword: adminPassword
      tags: union(tags, empty(machine.ring) ? {} : { PatchRing: machine.ring })
    }
  }
]
