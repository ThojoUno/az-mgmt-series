metadata name = 'Episode 7: grant policy identities access to associate the DCR'
metadata description = 'Stage 2: preview and grant access to the already-created Episode 7 policy principals.'

targetScope = 'resourceGroup'

@description('Object ID of the system-assigned identity on ep07-windows-events in the target workload resource group.')
@minLength(36)
@maxLength(36)
param windowsPrincipalId string

@description('Object ID of the system-assigned identity on ep07-linux-syslog in the target workload resource group.')
@minLength(36)
@maxLength(36)
param linuxPrincipalId string

var policyPrincipalIds = [windowsPrincipalId, linuxPrincipalId]

module workloadAccess 'modules/workload-access.bicep' = {
  name: 'ep07-workload-access'
  params: {
    principalIds: policyPrincipalIds
  }
}

module ruleAccess 'modules/dcr-read.bicep' = {
  name: 'ep07-dcr-read'
  scope: resourceGroup('rg-ep06-events-rule')
  params: {
    principalIds: policyPrincipalIds
  }
}
