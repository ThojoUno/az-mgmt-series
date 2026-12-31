using 'events-rule.bicep'

// Copy this file to events-rule.local.bicepparam and set your workspace's resource ID there.

param location = 'eastus'
param workspaceResourceId = '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-alz-logging-eastus/providers/Microsoft.OperationalInsights/workspaces/law-alz-eastus'
param vmResourceGroupName = 'rg-ep06-ama-dcr'
param vmNames = ['vm-ep06-win', 'vm-ep06-linux']
param associateRule = bool(readEnvironmentVariable('ASSOCIATE_RULE', 'false'))
param tags = { Purpose: 'az-mgmt-series', Episode: '06' }
