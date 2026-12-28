param location string
param associateRules bool
param vmSize string

@secure()
param adminUsername string

@secure()
param adminPassword string

param tags object

var machines = [
  {
    name: 'vm-ep06-win'
    computerName: 'ep06-win'
    osType: 'Windows'
    agentType: 'AzureMonitorWindowsAgent'
    imageReference: {
      publisher: 'MicrosoftWindowsServer'
      offer: 'WindowsServer'
      sku: '2025-datacenter-azure-edition'
      version: 'latest'
    }
  }
  {
    name: 'vm-ep06-linux'
    computerName: 'ep06-linux'
    osType: 'Linux'
    agentType: 'AzureMonitorLinuxAgent'
    imageReference: {
      publisher: 'Canonical'
      offer: 'ubuntu-24_04-lts'
      sku: 'server'
      version: 'latest'
    }
  }
]

// --- Workspace: where the data ends up -------------------------------------------------

module workspace 'br/public:avm/res/operational-insights/workspace:0.16.2' = {
  name: 'workspace'
  params: {
    name: 'log-ep06'
    location: location
    dataRetention: 30
    dailyQuotaGb: '1'
    tags: tags
  }
}

// --- Network: outbound only, through a NAT gateway -------------------------------------

resource natIp 'Microsoft.Network/publicIPAddresses@2025-05-01' = {
  name: 'pip-ep06-nat'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource nat 'Microsoft.Network/natGateways@2025-05-01' = {
  name: 'ng-ep06'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIpAddresses: [{ id: natIp.id }] }
}

resource nsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-ep06'
  location: location
  tags: tags
}

resource vnet 'Microsoft.Network/virtualNetworks@2025-05-01' = {
  name: 'vnet-ep06'
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.60.0.0/24'] }
    subnets: [
      {
        name: 'snet-vms'
        properties: {
          addressPrefix: '10.60.0.0/26'
          defaultOutboundAccess: false
          natGateway: { id: nat.id }
          networkSecurityGroup: { id: nsg.id }
        }
      }
    ]
  }
}

// --- Virtual machines ------------------------------------------------------------------

module vms 'br/public:avm/res/compute/virtual-machine:0.22.2' = [
  for machine in machines: {
    name: machine.name
    params: {
      name: machine.name
      computerName: machine.computerName
      location: location
      tags: tags
      osType: machine.osType
      vmSize: vmSize
      availabilityZone: -1
      encryptionAtHost: false
      adminUsername: adminUsername
      adminPassword: adminPassword
      imageReference: machine.imageReference
      osDisk: {
        diskSizeGB: 128
        managedDisk: { storageAccountType: 'StandardSSD_LRS' }
      }
      nicConfigurations: [
        {
          nicSuffix: '-nic'
          enableAcceleratedNetworking: false
          ipConfigurations: [{ name: 'ipconfig1', subnetResourceId: vnet.properties.subnets[0].id }]
        }
      ]
      // The agent signs in with this identity to fetch its rules.
      managedIdentities: { systemAssigned: true }
    }
  }
]

resource vm 'Microsoft.Compute/virtualMachines@2025-04-01' existing = [for machine in machines: { name: machine.name }]

// --- 1. The agent: collects data, but only when a rule tells it what to collect ---------

resource agent 'Microsoft.Compute/virtualMachines/extensions@2025-04-01' = [
  for (machine, i) in machines: {
    parent: vm[i]
    name: machine.agentType
    location: location
    tags: tags
    dependsOn: [vms]
    properties: {
      publisher: 'Microsoft.Azure.Monitor'
      type: machine.agentType
      typeHandlerVersion: '1.0'
      autoUpgradeMinorVersion: true
      enableAutomaticUpgrade: true
    }
  }
]

// --- 2. The rules: what to collect and where to send it ---------------------------------

module rules 'rules.bicep' = {
  name: 'rules'
  params: {
    location: location
    workspaceResourceId: workspace.outputs.resourceId
    tags: tags
  }
}

// --- 3. The associations: which machine follows which rule ------------------------------
// Two VMs and three rules make four associations. Each one links one VM to one rule.

resource performance 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
  for (machine, i) in machines: if (associateRules) {
    scope: vm[i]
    name: 'dcra-performance'
    dependsOn: [agent]
    properties: { dataCollectionRuleId: rules.outputs.performanceRuleId }
  }
]

resource windowsEvents 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = if (associateRules) {
  scope: vm[0]
  name: 'dcra-windows-events'
  dependsOn: [agent]
  properties: { dataCollectionRuleId: rules.outputs.windowsEventsRuleId }
}

resource linuxSyslog 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = if (associateRules) {
  scope: vm[1]
  name: 'dcra-linux-syslog'
  dependsOn: [agent]
  properties: { dataCollectionRuleId: rules.outputs.linuxSyslogRuleId }
}

output workspaceId string = workspace.outputs.logAnalyticsWorkspaceId
