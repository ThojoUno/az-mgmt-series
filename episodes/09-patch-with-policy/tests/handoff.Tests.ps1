BeforeAll {
    $episode = Join-Path $PSScriptRoot '..'
    $vmPair = "in~ \('REPLACE_WITH_WINDOWS_VM_RESOURCE_ID', 'REPLACE_WITH_LINUX_VM_RESOURCE_ID'\)"
}

Describe 'Resource Graph evidence for the selected workload' {
    It 'limits assessment parents to the two full VM IDs' {
        $query = Get-Content (Join-Path $episode 'queries/assessment.kql') -Raw
        $query | Should -Match "split\(tolower\(id\), '/patchassessmentresults/'\)"
        $query | Should -Match "\| where VmId $vmPair"
        $query | Should -Match 'Status = tostring\(properties.status\)'
    }

    It 'limits coverage to the two full VM IDs but retains all their direct schedules' {
        $query = Get-Content (Join-Path $episode 'queries/coverage.kql') -Raw
        $query | Should -Match "\| where id $vmPair"
        $query | Should -Match '(?s)join kind=leftouter \(\s*maintenanceresources\s*\| where type.*?\n\s*\| project VmId.*?\) on VmId'
        $query | Should -Not -Match 'resourceGroup\s*=~|mc-ep09-'
    }

    It 'limits run evidence to the selected VM IDs and their Episode 9 maintenance IDs' {
        $query = Get-Content (Join-Path $episode 'queries/runs.kql') -Raw
        [regex]::Matches($query, "\| where VmId $vmPair").Count | Should -Be 2
        $query | Should -Match "strcat\(.*split\(VmId, '/providers/microsoft.compute/virtualmachines/'\).*'/providers/microsoft.maintenance/maintenanceconfigurations/'\)"
        $query | Should -Match "ScheduleId == strcat\(ScheduleScope, 'mc-ep09-dev'\) or ScheduleId == strcat\(ScheduleScope, 'mc-ep09-prod'\)"
        $query | Should -Match 'properties\.correlationId'
        $query | Should -Match 'properties\.maintenanceRunId'
        $query | Should -Match 'join kind=leftouter'
        $query | Should -Match '\) on VmId, RunId'
        $query | Should -Match "Status = iff\(isempty\(InstallRecordId\), 'No matching install result', Status\)"
    }
}
