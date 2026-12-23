metadata name = 'Episode 6 lab'
metadata description = 'Two VMs with the Azure Monitor Agent, three data collection rules, and associations you switch on during the demo.'

targetScope = 'subscription'

@description('Region for everything in the lab. A data collection rule must be in the same region as its workspace.')
param location string = deployment().location

param resourceGroupName string = 'rg-ep06-ama-dcr'

@description('Start with false: the agent is installed but has nothing to do. Deploy again with true to connect the rules.')
param associateRules bool = false

param vmSize string = 'Standard_B2as_v2'
param adminUsername string = 'labadmin'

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
    associateRules: associateRules
    vmSize: vmSize
    adminUsername: adminUsername
    adminPassword: adminPassword
    tags: tags
  }
}

output workspaceId string = lab.outputs.workspaceId
