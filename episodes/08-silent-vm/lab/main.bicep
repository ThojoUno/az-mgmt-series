metadata name = 'Episode 8 lab'
metadata description = 'Four VMs with the Azure Monitor Agent installed. Each one has a different fault, so each needs a different fix.'

targetScope = 'subscription'

@description('Region for everything in the lab. A data collection rule must be in the same region as its workspace.')
param location string = deployment().location

param resourceGroupName string = 'rg-ep08-silent-vm'
param vmSize string = 'Standard_B2as_v2'

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object = {}

resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module lab 'modules/lab.bicep' = {
  name: 'ep08-lab'
  scope: rg
  params: {
    location: location
    vmSize: vmSize
    adminUsername: adminUsername
    adminPassword: adminPassword
    tags: tags
  }
}
