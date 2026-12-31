// Who can open the report: an app registration for sign-in, and a group for permission.
extension 'br:mcr.microsoft.com/bicep/extensions/microsoftgraph/v1.0:1.0.0'

param location string
param siteName string
param tags object

// Lets the site prove who it is without a client secret that can leak or expire.
module identity 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = {
  name: 'identity'
  params: { name: 'id-estate-report', location: location, tags: tags }
}

resource app 'Microsoft.Graph/applications@v1.0' = {
  uniqueName: siteName
  displayName: 'Estate report'
  signInAudience: 'AzureADMyOrg' // Only accounts in this tenant can sign in
  groupMembershipClaims: 'SecurityGroup' // Puts the person's groups in the token, so the site can check them
  web: {
    redirectUris: ['https://${siteName}.azurewebsites.net/.auth/login/aad/callback']
    implicitGrantSettings: { enableIdTokenIssuance: true }
  }

  resource trustSiteIdentity 'federatedIdentityCredentials@v1.0' = {
    name: '${app.uniqueName}/site-identity'
    audiences: ['api://AzureADTokenExchange']
    issuer: '${environment().authentication.loginEndpoint}${tenant().tenantId}/v2.0'
    subject: identity.outputs.principalId
  }
}

resource enterpriseApp 'Microsoft.Graph/servicePrincipals@v1.0' = {
  appId: app.appId
}

resource readers 'Microsoft.Graph/groups@v1.0' = {
  uniqueName: '${siteName}-readers'
  displayName: 'Estate report readers'
  description: 'Can open the estate report. It lists servers with missing updates, so keep this group small.'
  mailEnabled: false
  mailNickname: 'estate-report-readers'
  securityEnabled: true
}

output clientId string = app.appId
output readersGroupId string = readers.id
output identityResourceId string = identity.outputs.resourceId
output identityClientId string = identity.outputs.clientId
