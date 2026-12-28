param location string
param vmSize string

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object

// --- The four faults ---------------------------------------------------------------------
// Spoilers. Every VM gets the same agent, set to sign in as id-ep08-agent.

var machines = [
  { name: 'vm-ep08-1', identity: 'app', subnet: 'open', rule: 'appLogs' } // The agent's identity isn't on the VM
  { name: 'vm-ep08-2', identity: 'agent', subnet: 'open', rule: '' } // No rule is associated
  { name: 'vm-ep08-3', identity: 'agent', subnet: 'blocked', rule: 'appLogs' } // The network blocks Azure Monitor
  { name: 'vm-ep08-4', identity: 'agent', subnet: 'open', rule: 'systemLogs' } // The rule doesn't collect the app's log
]

// --- Identities --------------------------------------------------------------------------

module agentIdentity 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = {
  name: 'agent-identity'
  params: { name: 'id-ep08-agent', location: location, tags: tags }
}

// Stands in for an identity that an application already uses.
module appIdentity 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = {
  name: 'app-identity'
  params: { name: 'id-ep08-app', location: location, tags: tags }
}

// --- Workspace and rules -----------------------------------------------------------------

module workspace 'br/public:avm/res/operational-insights/workspace:0.16.2' = {
  name: 'workspace'
  params: {
    name: 'log-ep08'
    location: location
    dataRetention: 30
    dailyQuotaGb: '1'
    tags: tags
  }
}

// Both rules are valid. They collect different syslog facilities, so they can be used together.
var rules = [
  { name: 'dcr-ep08-app-logs', description: 'Application messages', facilities: ['user'] }
  {
    name: 'dcr-ep08-system-logs'
    description: 'Operating system messages'
    facilities: ['auth', 'authpriv', 'daemon', 'syslog']
  }
]

module dataCollectionRules 'br/public:avm/res/insights/data-collection-rule:0.11.0' = [
  for rule in rules: {
    name: rule.name
    params: {
      name: rule.name
      location: location
      tags: tags
      dataCollectionRuleProperties: {
        kind: 'Linux'
        description: rule.description
        dataSources: {
          syslog: [
            {
              name: 'syslog'
              streams: ['Microsoft-Syslog']
              facilityNames: rule.facilities
              logLevels: ['Warning', 'Error', 'Critical', 'Alert', 'Emergency']
            }
          ]
        }
        destinations: {
          logAnalytics: [{ name: 'workspace', workspaceResourceId: workspace.outputs.resourceId }]
        }
        dataFlows: [{ streams: ['Microsoft-Syslog'], destinations: ['workspace'] }]
      }
    }
  }
]

// --- Network: outbound only, through a NAT gateway ---------------------------------------

resource natIp 'Microsoft.Network/publicIPAddresses@2025-05-01' = {
  name: 'pip-ep08-nat'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource nat 'Microsoft.Network/natGateways@2025-05-01' = {
  name: 'ng-ep08'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIpAddresses: [{ id: natIp.id }] }
}

resource openNsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-ep08-open'
  location: location
  tags: tags
}

resource blockedNsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-ep08-blocked'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'DenyAzureMonitor'
        properties: {
          direction: 'Outbound'
          access: 'Deny'
          priority: 100
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'AzureMonitor'
          destinationPortRange: '443'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2025-05-01' = {
  name: 'vnet-ep08'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.80.0.0/24'] }
    subnets: [
      {
        name: 'snet-open'
        properties: {
          addressPrefix: '10.80.0.0/26'
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: openNsg.id }
        }
      }
      {
        name: 'snet-blocked'
        properties: {
          addressPrefix: '10.80.0.64/26'
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: blockedNsg.id }
        }
      }
    ]
  }
}

// --- Virtual machines --------------------------------------------------------------------

module vms 'br/public:avm/res/compute/virtual-machine:0.22.2' = [
  for machine in machines: {
    name: machine.name
    params: {
      name: machine.name
      computerName: machine.name
      location: location
      tags: tags
      osType: 'Linux'
      vmSize: vmSize
      availabilityZone: -1
      encryptionAtHost: false
      adminUsername: adminUsername
      adminPassword: adminPassword
      imageReference: {
        publisher: 'Canonical'
        offer: 'ubuntu-24_04-lts'
        sku: 'server'
        version: 'latest'
      }
      osDisk: {
        diskSizeGB: 64
        managedDisk: { storageAccountType: 'StandardSSD_LRS' }
      }
      nicConfigurations: [
        {
          nicSuffix: '-nic'
          enableAcceleratedNetworking: false
          ipConfigurations: [
            { name: 'ipconfig1', subnetResourceId: '${vnet.id}/subnets/snet-${machine.subnet}' }
          ]
        }
      ]
      managedIdentities: {
        userAssignedResourceIds: [
          machine.identity == 'agent' ? agentIdentity.outputs.resourceId : appIdentity.outputs.resourceId
        ]
      }
    }
  }
]

resource vm 'Microsoft.Compute/virtualMachines@2025-04-01' existing = [for machine in machines: { name: machine.name }]

// The same extension and settings that the built-in policy in episode 7 deploys.
resource agent 'Microsoft.Compute/virtualMachines/extensions@2025-04-01' = [
  for (machine, i) in machines: {
    parent: vm[i]
    name: 'AzureMonitorLinuxAgent'
    location: location
    tags: tags
    dependsOn: [vms]
    properties: {
      publisher: 'Microsoft.Azure.Monitor'
      type: 'AzureMonitorLinuxAgent'
      typeHandlerVersion: '1.0'
      autoUpgradeMinorVersion: true
      enableAutomaticUpgrade: true
      settings: {
        authentication: {
          managedIdentity: {
            'identifier-name': 'mi_res_id'
            'identifier-value': agentIdentity.outputs.resourceId
          }
        }
      }
    }
  }
]

resource association 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
  for (machine, i) in machines: if (!empty(machine.rule)) {
    scope: vm[i]
    name: 'dcra-ep08'
    dependsOn: [agent]
    properties: {
      dataCollectionRuleId: machine.rule == 'appLogs'
        ? dataCollectionRules[0].outputs.resourceId
        : dataCollectionRules[1].outputs.resourceId
    }
  }
]
