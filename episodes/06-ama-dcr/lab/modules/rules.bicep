metadata description = 'Three small data collection rules. Each has the same three parts: sources, destinations and flows.'

param location string
param workspaceResourceId string
param tags object

var destinations = {
  logAnalytics: [{ name: 'workspace', workspaceResourceId: workspaceResourceId }]
}

module performance 'br/public:avm/res/insights/data-collection-rule:0.11.0' = {
  name: 'dcr-performance'
  params: {
    name: 'dcr-ep06-performance'
    location: location
    tags: tags
    dataCollectionRuleProperties: {
      kind: 'All'
      description: 'CPU, memory and disk for every machine'
      dataSources: {
        performanceCounters: [
          {
            name: 'windows'
            streams: ['Microsoft-Perf']
            samplingFrequencyInSeconds: 60
            counterSpecifiers: [
              '\\Processor Information(_Total)\\% Processor Time'
              '\\Memory\\Available Bytes'
              '\\LogicalDisk(_Total)\\% Free Space'
            ]
          }
          {
            name: 'linux'
            streams: ['Microsoft-Perf']
            samplingFrequencyInSeconds: 60
            counterSpecifiers: [
              'Processor(*)\\% Processor Time'
              'Memory(*)\\% Used Memory'
              'Logical Disk(*)\\% Used Space'
            ]
          }
        ]
      }
      destinations: destinations
      dataFlows: [{ streams: ['Microsoft-Perf'], destinations: ['workspace'] }]
    }
  }
}

module windowsEvents 'br/public:avm/res/insights/data-collection-rule:0.11.0' = {
  name: 'dcr-windows-events'
  params: {
    name: 'dcr-ep06-windows-events'
    location: location
    tags: tags
    dataCollectionRuleProperties: {
      kind: 'Windows'
      description: 'System and Application events, warning and above'
      dataSources: {
        windowsEventLogs: [
          {
            name: 'events'
            streams: ['Microsoft-Event']
            xPathQueries: [
              'System!*[System[(Level=1 or Level=2 or Level=3)]]'
              'Application!*[System[(Level=1 or Level=2 or Level=3)]]'
            ]
          }
        ]
      }
      destinations: destinations
      dataFlows: [
        {
          streams: ['Microsoft-Event']
          destinations: ['workspace']
          // Drops our pretend noisy event before it reaches the workspace.
          transformKql: 'source | where EventID != 999'
        }
      ]
    }
  }
}

module linuxSyslog 'br/public:avm/res/insights/data-collection-rule:0.11.0' = {
  name: 'dcr-linux-syslog'
  params: {
    name: 'dcr-ep06-linux-syslog'
    location: location
    tags: tags
    dataCollectionRuleProperties: {
      kind: 'Linux'
      description: 'Syslog, warning and above'
      dataSources: {
        syslog: [
          {
            name: 'syslog'
            streams: ['Microsoft-Syslog']
            facilityNames: ['auth', 'authpriv', 'daemon', 'syslog', 'user']
            logLevels: ['Warning', 'Error', 'Critical', 'Alert', 'Emergency']
          }
        ]
      }
      destinations: destinations
      dataFlows: [{ streams: ['Microsoft-Syslog'], destinations: ['workspace'] }]
    }
  }
}

output performanceRuleId string = performance.outputs.resourceId
output windowsEventsRuleId string = windowsEvents.outputs.resourceId
output linuxSyslogRuleId string = linuxSyslog.outputs.resourceId
