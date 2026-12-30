metadata name = 'Episode 0 lab: subscription'
metadata description = 'Budget, activity log, alerts and a network for one subscription. Nothing here has a fixed charge.'

targetScope = 'subscription'

param location string = deployment().location
param resourceGroupName string = 'rg-zero'
param alertEmail string

@description('In your billing currency. The first email is sent at 1% of this.')
param budgetAmount int = 1

param tags object = {}

module rg 'br/public:avm/res/resources/resource-group:0.4.4' = {
  name: 'ep00-rg'
  params: { name: resourceGroupName, location: location, tags: tags }
}

module lab 'modules/lab.bicep' = {
  name: 'ep00-lab'
  scope: resourceGroup(resourceGroupName)
  dependsOn: [rg]
  params: { location: location, alertEmail: alertEmail, tags: tags }
}

// Free to send, and free to keep for 90 days.
module activityLog 'br/public:avm/res/insights/diagnostic-setting:0.1.4' = {
  name: 'ep00-activity-log'
  params: {
    name: 'ds-zero-activity-log'
    location: location
    workspaceResourceId: lab.outputs.workspaceResourceId
    logCategoriesAndGroups: [
      { category: 'Administrative' }
      { category: 'Policy' }
      { category: 'Security' }
      { category: 'ServiceHealth' }
      { category: 'ResourceHealth' }
      { category: 'Alert' }
      { category: 'Recommendation' }
      { category: 'Autoscale' }
    ]
    metricCategories: []
  }
}

// A budget sends email. It doesn't stop anything.
module budget 'br/public:avm/res/consumption/budget/sub-scope:0.1.0' = {
  name: 'ep00-budget'
  params: {
    name: 'budget-zero'
    location: location
    amount: budgetAmount
    thresholds: [1, 50, 100]
    contactEmails: [alertEmail]
  }
}
