BeforeDiscovery {
    $sample = (bicep build-params "$PSScriptRoot/../main.sample.bicepparam" --stdout | ConvertFrom-Json).parametersJson | ConvertFrom-Json
    $rings = $sample.parameters.subscriptions.value | ForEach-Object {
        $sub = $_.name; $_.patchRings | ForEach-Object { @{ Sub = $sub; Name = $_.name; Ring = $_ } }
    }
}

BeforeAll {
    $root = Resolve-Path "$PSScriptRoot/.."
    $templateText = bicep build "$root/main.bicep" --stdout | Out-String
    if ($LASTEXITCODE -ne 0) { throw 'main.bicep does not compile' }
    $subscriptionSource = Get-Content "$root/modules/subscription.bicep" -Raw

    # Date of the nth weekday of a month plus an offset, as Azure reads "Month Second Tuesday Offset1"
    function Get-RunDate([string] $RecurEvery, [int] $Year, [int] $Month) {
        if ($RecurEvery -notmatch '^Month (First|Second|Third|Fourth) (\w+day)(?: Offset(-?[0-6]))?$') { throw "Unsupported: $RecurEvery" }
        $week = @{ First = 0; Second = 1; Third = 2; Fourth = 3 }[$Matches[1]]
        $offset = if ($Matches[3]) { [int]$Matches[3] } else { 0 }
        $first = [datetime]::new($Year, $Month, 1)
        $delta = ([int][DayOfWeek]$Matches[2] - [int]$first.DayOfWeek + 7) % 7
        $first.AddDays($delta + 7 * $week + $offset)
    }
}

Describe 'Patch Tuesday timing' {
    It 'shows the v1 bug: second Wednesday comes before Patch Tuesday in July 2026' {
        Get-RunDate 'Month Second Wednesday' 2026 7 | Should -BeLessThan (Get-RunDate 'Month Second Tuesday' 2026 7)
    }

    It 'runs <Sub>/<Name> after Patch Tuesday in every month from 2026 to 2035' -ForEach $rings {
        foreach ($y in 2026..2035) { foreach ($m in 1..12) {
            Get-RunDate $Ring.recurEvery $y $m | Should -BeGreaterThan (Get-RunDate 'Month Second Tuesday' $y $m)
        } }
    }

    It 'always gives dev exactly seven days before prod' {
        foreach ($y in 2026..2035) { foreach ($m in 1..12) {
            $gap = (Get-RunDate 'Month Third Tuesday Offset1' $y $m) - (Get-RunDate 'Month Second Tuesday Offset1' $y $m)
            $gap.Days | Should -Be 7
        } }
    }
}

Describe 'Sample settings' {
    It 'keeps <Sub>/<Name> inside the 01:30 to 03:55 window Azure allows' -ForEach $rings {
        [timespan]$Ring.duration | Should -BeGreaterOrEqual ([timespan]'01:30')
        [timespan]$Ring.duration | Should -BeLessOrEqual ([timespan]'03:55')
    }

    It 'contains only placeholder subscription IDs and contoso.com addresses' {
        $text = Get-Content "$PSScriptRoot/../main.sample.bicepparam" -Raw
        [regex]::Matches($text, '[0-9a-f]{8}-[0-9a-f-]{27}').Value | ForEach-Object { $_ | Should -Match '^00000000-' }
        [regex]::Matches($text, '[\w.]+@([\w.]+)') | ForEach-Object { $_.Groups[1].Value | Should -Be 'contoso.com' }
    }
}

Describe 'Template' {
    It 'passes the ring duration to the maintenance window' {
        $subscriptionSource | Should -Match 'duration: ring\.duration'
    }
    It 'alerts on a single failed machine' {
        $subscriptionSource | Should -Match "operator: 'GreaterThan'\s+threshold: 0"
    }
    It 'does not deploy an alert processing rule' {
        $templateText | Should -Not -Match 'Microsoft.AlertsManagement/actionRules'
    }
    It 'covers Azure VMs and Arc servers in assessment' {
        $templateText | Should -Match '59efceea-0c96-497e-a4a1-4eb2290dac15'
        $templateText | Should -Match 'bfea026e-043f-4ff4-9d1b-bf301ca7ff46'
    }
}
