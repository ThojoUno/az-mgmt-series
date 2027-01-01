metadata name = 'Episode 6: events and syslog rule'
metadata description = 'Adds an unassociated Windows events and Linux syslog DCR using the existing ALZ workspace.'

targetScope = 'subscription'

@description('The landing zone workspace. The rule must be in the same region.')
param workspaceResourceId string

@description('Region of the workspace.')
param location string

param tags object = {}

resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: 'rg-ep06-events-rule'
  location: location
  tags: tags
}

module rule 'br/public:avm/res/insights/data-collection-rule:0.11.0' = {
  name: 'ep06-events-rule'
  scope: rg
  params: {
    name: 'dcr-ep06-events'
    location: location
    tags: tags
    enableTelemetry: false
    dataCollectionRuleProperties: {
      kind: 'All'
      description: 'Windows events and Linux syslog, warning and above'
      dataSources: {
        windowsEventLogs: [
          {
            name: 'windows-events'
            streams: ['Microsoft-Event']
            xPathQueries: [
              'System!*[System[(Level=1 or Level=2 or Level=3)]]'
              'Application!*[System[(Level=1 or Level=2 or Level=3)]]'
            ]
          }
        ]
        syslog: [
          {
            name: 'linux-syslog'
            streams: ['Microsoft-Syslog']
            facilityNames: ['auth', 'authpriv', 'daemon', 'kern', 'syslog', 'user']
            logLevels: ['Warning', 'Error', 'Critical', 'Alert', 'Emergency']
          }
        ]
      }
      destinations: {
        logAnalytics: [{ name: 'workspace', workspaceResourceId: workspaceResourceId }]
      }
      dataFlows: [
        {
          streams: ['Microsoft-Event']
          destinations: ['workspace']
          // Drops our pretend noisy event before it reaches the workspace.
          transformKql: 'source | where EventID != 999'
        }
        {
          streams: ['Microsoft-Syslog']
          destinations: ['workspace']
          transformKql: 'source | where SyslogMessage !has "EP06 drop me"'
        }
      ]
    }
  }
}

output ruleId string = rule.outputs.resourceId
