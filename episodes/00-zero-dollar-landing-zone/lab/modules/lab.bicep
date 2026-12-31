param location string
param alertEmail string
param tags object

module workspace 'br/public:avm/res/operational-insights/workspace:0.16.2' = {
  name: 'workspace'
  params: {
    name: 'log-zero'
    location: location
    tags: tags
    dataRetention: 30
    // 0.16 GB x 31 days = 4.96 GB, just under the free 5 GB a month.
    // The free 5 GB is shared by the whole billing account, and the cap can overshoot.
    dailyQuotaGb: '0.16'
  }
}

module nsg 'br/public:avm/res/network/network-security-group:0.5.4' = {
  name: 'nsg'
  params: { name: 'nsg-zero', location: location, tags: tags }
}

module vnet 'br/public:avm/res/network/virtual-network:0.11.0' = {
  name: 'vnet'
  params: {
    name: 'vnet-zero'
    location: location
    tags: tags
    addressPrefixes: ['10.0.0.0/24']
    subnets: [
      {
        name: 'snet-workload'
        addressPrefix: '10.0.0.0/26'
        networkSecurityGroupResourceId: nsg.outputs.resourceId
        defaultOutboundAccess: false // Getting out to the internet is where a network starts to cost money
      }
    ]
  }
}

module actionGroup 'br/public:avm/res/insights/action-group:0.8.0' = {
  name: 'action-group'
  params: {
    name: 'ag-zero'
    groupShortName: 'zero'
    tags: tags
    emailReceivers: [{ name: 'email', emailAddress: alertEmail, useCommonAlertSchema: true }]
  }
}

// Activity log alerts are free, up to 100 rules in a subscription.
module serviceHealth 'br/public:avm/res/insights/activity-log-alert:0.4.2' = {
  name: 'alert-service-health'
  params: {
    name: 'alert-zero-service-health'
    alertDescription: 'Azure reported a problem, maintenance or an advisory that affects this subscription.'
    tags: tags
    conditions: [{ field: 'category', equals: 'ServiceHealth' }]
    actions: [{ actionGroupId: actionGroup.outputs.resourceId }]
  }
}

module firewallRuleChanged 'br/public:avm/res/insights/activity-log-alert:0.4.2' = {
  name: 'alert-nsg-rule'
  params: {
    name: 'alert-zero-nsg-rule-changed'
    alertDescription: 'Someone added or changed a network security group rule.'
    tags: tags
    conditions: [
      { field: 'category', equals: 'Administrative' }
      { field: 'operationName', equals: 'Microsoft.Network/networkSecurityGroups/securityRules/write' }
      { field: 'status', equals: 'Succeeded' }
    ]
    actions: [{ actionGroupId: actionGroup.outputs.resourceId }]
  }
}

output workspaceResourceId string = workspace.outputs.resourceId
