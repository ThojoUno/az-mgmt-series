using 'main.bicep'

param associateRules = bool(readEnvironmentVariable('ASSOCIATE_RULES', 'false'))
param adminUsername = 'labadmin'
param adminPassword = readEnvironmentVariable('LAB_ADMIN_PASSWORD')
param tags = { Purpose: 'az-mgmt-series', Episode: '06' }
