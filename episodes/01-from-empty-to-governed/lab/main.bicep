metadata name = 'Episode 1 demo VM'
metadata description = 'One ordinary Windows VM. It asks for no monitoring, patching or alerts, so anything it gains came from the landing zone.'

targetScope = 'subscription'

@description('Region for the demo. Use the region your patch ring is deployed in.')
param location string = deployment().location

param resourceGroupName string = 'rg-ep01-demo'
param vmSize string = 'Standard_B2as_v2'
@secure()
param adminUsername string

@secure()
param adminPassword string

@description('Must match a machine tag on one of your patch rings. This is the only thing the VM owner has to get right.')
param updateRing string = 'dev'

param tags object = {}

module rg 'br/public:avm/res/resources/resource-group:0.4.4' = {
  name: 'ep01-rg'
  params: {
    name: resourceGroupName
    location: location
    tags: tags
  }
}

module demo 'modules/demo.bicep' = {
  name: 'ep01-demo'
  scope: resourceGroup(resourceGroupName)
  dependsOn: [rg]
  params: {
    location: location
    vmSize: vmSize
    adminUsername: adminUsername
    adminPassword: adminPassword
    updateRing: updateRing
    tags: tags
  }
}
