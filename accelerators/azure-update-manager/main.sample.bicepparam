using 'main.bicep'

// Copy this file to main.local.bicepparam, which git ignores, and edit the copy.
// This repo is public: keep real subscription IDs and email addresses out of the sample.

// Start here. Review the compliance results, then change to Default.
param policyEnforcementMode = 'DoNotEnforce'

param subscriptions = [
  {
    subscriptionId: '00000000-0000-0000-0000-000000000001'
    name: 'corp-dev'
    alertEmailAddresses: ['patching@contoso.com']
    tags: { Environment: 'Dev' }
    patchRings: [
      {
        name: 'dev'
        // The day after Patch Tuesday
        recurEvery: 'Month Second Tuesday Offset1'
        startDateTime: '2027-02-01 00:00'
        duration: '03:00'
        timeZone: 'Central Standard Time'
        operatingSystems: ['Windows', 'Linux']
        rebootSetting: 'IfRequired'
      }
    ]
  }
  {
    subscriptionId: '00000000-0000-0000-0000-000000000002'
    name: 'corp-prod'
    alertEmailAddresses: ['patching@contoso.com']
    tags: { Environment: 'Prod' }
    patchRings: [
      {
        name: 'prod'
        // One week after dev, every month
        recurEvery: 'Month Third Tuesday Offset1'
        startDateTime: '2027-02-01 00:00'
        duration: '03:55'
        timeZone: 'Central Standard Time'
        operatingSystems: ['Windows', 'Linux']
        rebootSetting: 'IfRequired'
      }
    ]
  }
]
