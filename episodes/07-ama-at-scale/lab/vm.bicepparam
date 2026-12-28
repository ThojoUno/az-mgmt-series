using 'vm.bicep'

param vmName = readEnvironmentVariable('VM_NAME')
param osType = readEnvironmentVariable('OS_TYPE')
param adminUsername = 'labadmin'
param adminPassword = readEnvironmentVariable('LAB_ADMIN_PASSWORD')
