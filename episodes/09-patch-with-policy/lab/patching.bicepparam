// Deploys the accelerator's patching module to one subscription. main.bicep in the accelerator
// runs this same module once for each subscription in a management group.
using '../../../accelerators/azure-update-manager/modules/subscription.bicep'

param location = 'eastus'
param workloadName = 'lab'
param alertEmailAddresses = [readEnvironmentVariable('ALERT_EMAIL')]
param tags = { Purpose: 'az-mgmt-series', Episode: '09' }
param enablePendingUpdatesAlert = false
param enableTelemetry = true

// Start here. The lab guide changes it to Default after the review.
param policyEnforcementMode = 'DoNotEnforce'

// Every ring needs a tag here. A ring without one would patch every VM in the subscription.
param patchRings = [
  {
    name: 'ep09-dev'
    recurEvery: 'Month Second Tuesday Offset1' // The day after Patch Tuesday
    startDateTime: '2027-02-01 00:00'
    duration: '03:00'
    timeZone: 'Central Standard Time'
    operatingSystems: ['Windows', 'Linux']
    rebootSetting: 'IfRequired'
    machineTags: [{ key: 'PatchRing', value: 'ep09-dev' }]
  }
  {
    name: 'ep09-prod'
    recurEvery: 'Month Third Tuesday Offset1' // Seven days after dev
    startDateTime: '2027-02-01 00:00'
    duration: '03:55'
    timeZone: 'Central Standard Time'
    operatingSystems: ['Windows', 'Linux']
    rebootSetting: 'IfRequired'
    machineTags: [{ key: 'PatchRing', value: 'ep09-prod' }]
  }
  {
    // Runs today, so there's a finished patch run to look at. Don't use a daily ring for real servers.
    name: 'ep09-demo'
    recurEvery: 'Day'
    startDateTime: readEnvironmentVariable('DEMO_START') // UTC, as yyyy-MM-dd HH:mm
    duration: '03:00'
    timeZone: 'UTC'
    operatingSystems: ['Windows', 'Linux']
    rebootSetting: 'IfRequired'
    machineTags: [{ key: 'PatchRing', value: 'ep09-demo' }]
  }
]
