using 'new-vm.bicep'

param adminUsername = 'labadmin'
param adminPassword = readEnvironmentVariable('LAB_ADMIN_PASSWORD')
param tags = { Purpose: 'az-mgmt-series', Episode: '09' }
