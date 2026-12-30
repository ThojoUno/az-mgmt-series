param location string
param runbookUri string
param firstRun string
param tags object

var suffix = uniqueString(resourceGroup().id)
var siteName = 'stapp-estate-${suffix}'
var storageAccountName = 'stestate${suffix}'
var automationAccountName = 'aa-estate-report'
var runbookName = 'Publish-EstateReport'
var scheduleName = 'daily'

module automation 'br/public:avm/res/automation/automation-account:0.20.0' = {
  name: 'automation'
  params: {
    name: automationAccountName
    location: location
    tags: tags
    skuName: 'Free' // Jobs fail after 500 minutes a month. On Basic, they'd start to cost money
    managedIdentities: { systemAssigned: true }
    runbooks: [{ name: runbookName, type: 'PowerShell', uri: runbookUri }]
    schedules: [{ name: scheduleName, frequency: 'Day', interval: 1, startTime: firstRun, timeZone: 'Etc/UTC' }]
    // The module names this link at random, so a second deployment would try to add it again
    jobSchedules: [
      {
        runbookName: runbookName
        scheduleName: scheduleName
        parameters: {
          SubscriptionId: subscription().subscriptionId
          ResourceGroupName: resourceGroup().name
          SiteName: siteName
          StorageAccountName: storageAccountName
        }
      }
    ]
  }
}

module site 'br/public:avm/res/web/static-site:0.9.6' = {
  name: 'site'
  params: {
    name: siteName
    location: location
    tags: tags
    sku: 'Free'
    stagingEnvironmentPolicy: 'Disabled' // Preview copies would be extra places for the report to leak
    allowConfigFileUpdates: true // The lock is in a config file, so this has to stay on
    roleAssignments: [
      {
        principalId: automation.outputs.systemAssignedMIPrincipalId!
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: 'Contributor' // On this one site only
      }
    ]
  }
}

// Holds the page for a minute or two while it's published. This is the one part that isn't always free.
module storage 'br/public:avm/res/storage/storage-account:0.33.4' = {
  name: 'storage'
  params: {
    name: storageAccountName
    location: location
    tags: tags
    skuName: 'Standard_LRS'
    allowSharedKeyAccess: false // Only Microsoft Entra ID can open it, or hand out a link
    allowBlobPublicAccess: false
    // Static Web Apps fetches the page from outside, from addresses Microsoft doesn't list
    publicNetworkAccess: 'Enabled'
    networkAcls: { bypass: 'AzureServices', defaultAction: 'Allow' }
    blobServices: {
      deleteRetentionPolicyEnabled: false // Deleted has to mean deleted: this is a list of weak spots
      containerDeleteRetentionPolicyEnabled: false
      containers: [{ name: 'publish' }]
    }
    roleAssignments: [
      {
        principalId: automation.outputs.systemAssignedMIPrincipalId!
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: 'Storage Blob Data Contributor'
      }
    ]
  }
}

output runbookPrincipalId string = automation.outputs.systemAssignedMIPrincipalId!
output siteName string = site.outputs.name
output siteHost string = site.outputs.defaultHostname
output automationAccountName string = automation.outputs.name
output storageAccountName string = storage.outputs.name
