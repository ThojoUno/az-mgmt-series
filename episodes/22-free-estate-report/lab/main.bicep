metadata name = 'Episode 22 lab: estate report'
metadata description = 'A runbook that publishes a daily report on your VMs to a web page that only one Entra group can open.'

targetScope = 'subscription'

param location string = deployment().location

param resourceGroupName string = 'rg-estate-report'

@description('Where Automation downloads the runbook from. It is copied in once, at deployment. For real use, point this at a commit or at your own copy.')
param runbookUri string = 'https://raw.githubusercontent.com/ThojoUno/az-mgmt-series/HEAD/episodes/22-free-estate-report/lab/Publish-EstateReport.ps1'

@description('First daily run. Defaults to 06:00 UTC tomorrow.')
param firstRun string = '${dateTimeAdd(utcNow(), 'P1D', 'yyyy-MM-dd')}T06:00:00Z'

param tags object = {}

module rg 'br/public:avm/res/resources/resource-group:0.4.4' = {
  name: 'ep22-rg'
  params: { name: resourceGroupName, location: location, tags: tags }
}

module lab 'modules/lab.bicep' = {
  name: 'ep22-lab'
  scope: resourceGroup(resourceGroupName)
  dependsOn: [rg]
  params: { location: location, runbookUri: runbookUri, firstRun: firstRun, tags: tags }
}

// The runbook can read the whole subscription, and change nothing outside this lab.
module reader 'br/public:avm/res/authorization/role-assignment/sub-scope:0.1.1' = {
  name: 'ep22-reader'
  params: {
    principalId: lab.outputs.runbookPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionIdOrName: 'Reader'
    location: location
  }
}

// Reuse existing ALZ assessment and policy state. The report assigns no policy.

output siteName string = lab.outputs.siteName
output siteHost string = lab.outputs.siteHost
output automationAccountName string = lab.outputs.automationAccountName
output clientId string = lab.outputs.clientId
output readersGroupId string = lab.outputs.readersGroupId
