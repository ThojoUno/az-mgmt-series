using 'main.bicep'

// Use the same future Central-time value for both previews and deployments.
param startDateTime = readEnvironmentVariable('EP09_START')

// Review the exact VM membership before overriding this to Default.
param policyEnforcementMode = 'DoNotEnforce'
