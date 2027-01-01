using 'policy.bicep'

param enforcementMode = readEnvironmentVariable('EP07_ENFORCEMENT_MODE', 'DoNotEnforce')

// Use exact imageReference.id values only for approved, AMA-supported images.
param listOfWindowsImageIdToInclude = []
param listOfLinuxImageIdToInclude = []
