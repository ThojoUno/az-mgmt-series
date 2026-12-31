param location string
param runbookUri string
param firstRun string
param tags object

var siteName = 'app-estate-${uniqueString(resourceGroup().id)}'
var runbookName = 'Publish-EstateReport'
var scheduleName = 'daily'
var identitySetting = 'OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID' // App Service looks for this exact name

module access 'access.bicep' = {
  name: 'access'
  params: { location: location, siteName: siteName, tags: tags }
}

module automation 'br/public:avm/res/automation/automation-account:0.20.0' = {
  name: 'automation'
  dependsOn: [access] // If sign-in can't be set up, stop here
  params: {
    name: 'aa-estate-report'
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
        }
      }
    ]
  }
}

module plan 'br/public:avm/res/web/serverfarm:0.7.1' = {
  name: 'plan'
  params: {
    name: 'asp-estate-report'
    location: location
    tags: tags
    skuName: 'F1' // Free: 60 CPU minutes a day, 1 GB of storage and no SLA
    skuCapacity: 1
  }
}

module site 'br/public:avm/res/web/site:0.24.1' = {
  name: 'site'
  params: {
    name: siteName
    location: location
    tags: tags
    kind: 'app'
    serverFarmResourceId: plan.outputs.resourceId
    clientAffinityEnabled: false
    managedIdentities: { userAssignedResourceIds: [access.outputs.identityResourceId] }
    siteConfig: { alwaysOn: false, use32BitWorkerProcess: true, minTlsVersion: '1.2', ftpsState: 'Disabled' } // alwaysOn isn't available on Free
    basicPublishingCredentialsPolicies: [{ name: 'scm', allow: false }, { name: 'ftp', allow: false }] // No publishing passwords
    configs: [
      { name: 'appsettings', properties: { '${identitySetting}': access.outputs.identityClientId } }
      {
        name: 'authsettingsV2'
        properties: {
          platform: { enabled: true }
          globalValidation: {
            requireAuthentication: true
            unauthenticatedClientAction: 'RedirectToLoginPage'
            redirectToProvider: 'azureactivedirectory'
          }
          identityProviders: {
            azureActiveDirectory: {
              enabled: true
              registration: {
                clientId: access.outputs.clientId
                clientSecretSettingName: identitySetting // The managed identity, not a secret
                openIdIssuer: '${environment().authentication.loginEndpoint}${tenant().tenantId}/v2.0'
              }
              validation: {
                // Without this, anyone in your tenant could read the report
                defaultAuthorizationPolicy: { allowedPrincipals: { groups: [access.outputs.readersGroupId] } }
              }
            }
          }
          login: {
            cookieExpiration: { convention: 'FixedTime', timeToExpiration: '01:00:00' } // Leaving the group takes effect within an hour
            tokenStore: { enabled: false }
          }
          httpSettings: { requireHttps: true }
        }
      }
    ]
    roleAssignments: [
      {
        principalId: automation.outputs.systemAssignedMIPrincipalId!
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: 'Website Contributor' // On this one site only
      }
    ]
  }
}

output runbookPrincipalId string = automation.outputs.systemAssignedMIPrincipalId!
output siteName string = site.outputs.name
output siteHost string = site.outputs.defaultHostname
output automationAccountName string = automation.outputs.name
output clientId string = access.outputs.clientId
output readersGroupId string = access.outputs.readersGroupId
