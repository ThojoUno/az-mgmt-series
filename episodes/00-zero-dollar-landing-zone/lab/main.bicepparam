using 'main.bicep'

param alertEmail = readEnvironmentVariable('ALERT_EMAIL')
param tags = { Purpose: 'az-mgmt-series', Episode: '00' }
