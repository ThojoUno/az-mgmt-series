BeforeAll {
    $lab = Join-Path $PSScriptRoot '../lab'
    $bicep = (Get-Command bicep -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $bicep) { $bicep = Join-Path $HOME '.azure/bin/bicep' }
    $templateText = & $bicep build --no-restore "$lab/main.bicep" --stdout | Out-String
    if ($LASTEXITCODE -ne 0) { throw 'Episode 9 main.bicep does not compile' }
    $template = $templateText | ConvertFrom-Json -AsHashtable
    $accessText = & $bicep build --no-restore "$lab/access.bicep" --stdout | Out-String
    if ($LASTEXITCODE -ne 0) { throw 'Episode 9 access.bicep does not compile' }
    $access = $accessText | ConvertFrom-Json -AsHashtable

    function Get-DeployableResourceType($Template) {
        $resources = if ($Template.resources -is [System.Collections.IDictionary]) {
            $Template.resources.Values
        } else {
            $Template.resources
        }
        foreach ($resource in $resources) {
            if ($resource.existing) { continue }
            if ($resource.type -eq 'Microsoft.Resources/deployments') {
                Get-DeployableResourceType $resource.properties.template
            } else {
                $resource.type
            }
        }
    }
}

Describe 'Scheduling on the existing Episode 6 resource group' {
    It 'can preview schedules and policy without referencing uncreated identities' {
        $grantModules = @($template.resources | Where-Object {
            $_.properties.parameters.Contains('principalId')
        })
        $grantModules.Count | Should -Be 0
        $templateText | Should -Not -Match 'outputs\.systemAssignedMIPrincipalId'
    }

    It 'limits Stage 1 to schedules and policy without granting Contributor' {
        $types = @(Get-DeployableResourceType $template)
        $types | Should -Contain 'Microsoft.Maintenance/maintenanceConfigurations'
        $types | Should -Contain 'Microsoft.Authorization/policyAssignments'
        # The pinned schedule module declares optional grants; none are enabled by these inputs.
        $schedule = $template.resources | Where-Object { $_.properties.parameters.Contains('maintenanceScope') }
        $schedule.properties.parameters.Contains('roleAssignments') | Should -BeFalse
        $otherTypes = @($types | Where-Object { $_ -notin @(
            'Microsoft.Maintenance/maintenanceConfigurations', 'Microsoft.Authorization/policyAssignments',
            'Microsoft.Authorization/roleAssignments', 'Microsoft.Authorization/locks'
        ) })
        $otherTypes.Count | Should -Be 0 -Because ($otherTypes -join ', ')
        $templateText | Should -Match 'ba0df93e-e4ac-479a-aac2-134bbae39a1a'
        [regex]::Matches($templateText, '/policyDefinitions/([0-9a-f-]{36})').Count | Should -Be 1
    }

    It 'limits both rings to opted-in Azure VMs in the deployment resource group' {
        $template.'$schema' | Should -Match '/deploymentTemplate\.json#'
        $modules = @($template.resources)
        foreach ($module in $modules) {
            $module.Contains('subscriptionId') | Should -BeFalse
            $module.Contains('resourceGroup') | Should -BeFalse
        }
        $rings = $template.variables.rings
        $rings.name | Should -Be @('dev', 'prod')
        $rings.recurEvery | Should -Be @('Month Second Tuesday Offset1', 'Month Third Tuesday Offset1')
        $policy = $modules | Where-Object { $_.properties.parameters.Contains('policyDefinitionId') }
        $policy | Should -Not -BeNullOrEmpty
        $params = $policy.properties.parameters
        $tagFilter = @($params.parameters.value.tagValues.value)
        $tagFilter.Count | Should -Be 1
        $tagFilter[0].key | Should -Be 'PatchRing'
        $tagFilter[0].value | Should -Match "format\('ep09-\{0\}', variables\('rings'\)\[copyIndex\(\)\]\.name\)"
        $params.resourceSelectors.value.selectors.kind | Should -Be 'resourceType'
        $params.resourceSelectors.value.selectors.in | Should -Be 'Microsoft.Compute/virtualMachines'
        $params.enforcementMode.value | Should -Be "[parameters('policyEnforcementMode')]"
    }

    It 'uses the current policy principal to name each resource-group Contributor grant' {
        $policies = @($template.resources | Where-Object { $_.properties.parameters.Contains('policyDefinitionId') })
        $policies.Count | Should -Be 1
        $policy = $policies[0]
        $policy.properties.parameters.Contains('roleDefinitionIds') | Should -BeFalse -Because 'the AVM policy module names its grants without the principal ID'

        $access.'$schema' | Should -Match '/deploymentTemplate\.json#'
        $grantModules = @($access.resources)
        $grantModules.Count | Should -Be 1
        $module = $grantModules[0]
        $module.Contains('subscriptionId') | Should -BeFalse
        $module.Contains('resourceGroup') | Should -BeFalse
        $module.Contains('dependsOn') | Should -BeFalse
        $module.copy.count | Should -Be "[length(variables('principals'))]"
        $module.properties.parameters.principalId.value | Should -Be "[variables('principals')[copyIndex()].principalId]"
        $access.variables.principals.ring | Should -Be @('dev', 'prod')
        $access.variables.principals.principalId | Should -Be @("[parameters('devPrincipalId')]", "[parameters('prodPrincipalId')]")
        foreach ($name in 'devPrincipalId', 'prodPrincipalId') {
            $access.parameters[$name].type | Should -Be 'string'
            $access.parameters[$name].Contains('defaultValue') | Should -BeFalse
        }
        $module.properties.parameters.roleDefinitionId.value | Should -Be "[variables('contributorRoleId')]"
        $access.variables.contributorRoleId | Should -Be '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c'
        @(Get-DeployableResourceType $access) | Should -Be @('Microsoft.Authorization/roleAssignments')
        $grant = $module.properties.template.resources[0]
        $grant.name | Should -Be "[guid(resourceGroup().id, parameters('roleDefinitionId'), parameters('principalId'))]"
        $grant.properties.principalId | Should -Be "[parameters('principalId')]"
        $grant.properties.roleDefinitionId | Should -Be "[parameters('roleDefinitionId')]"
        $grant.properties.principalType | Should -Be 'ServicePrincipal'
        $grant.Contains('scope') | Should -BeFalse
    }

    It 'provides a non-enforcing parameter file with an explicit, reusable start time' {
        $previousStart = $env:EP09_START
        try {
            $env:EP09_START = '2027-02-01 00:00'
            $paramBuild = & $bicep build-params --no-restore "$lab/main.bicepparam" --stdout | Out-String
            $LASTEXITCODE | Should -Be 0
            $sample = ($paramBuild | ConvertFrom-Json).parametersJson | ConvertFrom-Json
            $template.parameters.policyEnforcementMode.defaultValue | Should -Be 'DoNotEnforce'
            $sample.parameters.policyEnforcementMode.value | Should -Be 'DoNotEnforce'
            $sample.parameters.startDateTime.value | Should -Be $env:EP09_START
        } finally {
            $env:EP09_START = $previousStart
        }
    }
}
