metadata name = 'Episode 6 lab'
metadata description = 'Two plain VMs. In a landing zone subscription, policy adds the agent, an identity and the standard rules.'

targetScope = 'subscription'

@description('Region for the VMs. Use the same region as the landing zone workspace.')
param location string = deployment().location

param resourceGroupName string = 'rg-ep06-ama-dcr'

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
  name: 'ep06-lab'
  scope: rg
  params: {
    location: location
    vmSize: vmSize
    adminUsername: adminUsername
    adminPassword: adminPassword
    tags: tags
  }
}
