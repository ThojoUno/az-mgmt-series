using 'main.bicep'

param adminUsername = 'labadmin'
param adminPassword = readEnvironmentVariable('LAB_ADMIN_PASSWORD')
param windowsImageVersion = readEnvironmentVariable('WINDOWS_IMAGE_VERSION', 'latest')
param tags = { Purpose: 'az-mgmt-series', Episode: '09' }
