<#
.SYNOPSIS
  Publishes a private web page that lists VMs with missing updates or failed policies.
.DESCRIPTION
  Runs in Azure Automation as the account's managed identity. It needs Reader on the subscription,
  Contributor on the Static Web App, and Storage Blob Data Contributor on the storage account.

  The page names machines and their missing updates, so the script checks that the site is locked
  before it publishes the report, and again afterwards. Works in PowerShell 5.1 and 7.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [Parameter(Mandatory)] [string] $ResourceGroupName,
    [Parameter(Mandatory)] [string] $SiteName,
    [Parameter(Mandatory)] [string] $StorageAccountName
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Net.Http

$sitePath = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroupName/providers/Microsoft.Web/staticSites/$SiteName"
$siteApi = 'api-version=2025-03-01'

# The lock. It's published inside every zip, so the report can't go out without it.
$siteConfig = @'
{
  "routes": [
    { "route": "/.auth/login/github", "statusCode": 404 },
    { "route": "/*", "allowedRoles": ["report-reader"] }
  ],
  "responseOverrides": {
    "401": { "statusCode": 302, "redirect": "/.auth/login/aad" }
  },
  "globalHeaders": {
    "Cache-Control": "no-store",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'",
    "X-Robots-Tag": "noindex"
  }
}
'@

# ---- Azure ----

function Invoke-Arm {
    param([string] $Method, [string] $Path, $Body)

    $request = @{ Method = $Method; Path = $Path }
    if ($Body) { $request.Payload = $Body | ConvertTo-Json -Depth 10 }
    $response = Invoke-AzRestMethod @request
    if ($response.StatusCode -ge 400) { throw "$Method $Path failed ($($response.StatusCode)): $($response.Content)" }
    if ($response.Content) { $response.Content | ConvertFrom-Json }
}

function Search-Graph {
    param([string] $Query)

    $options = @{ resultFormat = 'objectArray'; '$top' = 1000 }
    do {
        $page = Invoke-Arm POST '/providers/Microsoft.ResourceGraph/resources?api-version=2022-10-01' @{
            subscriptions = @($SubscriptionId); query = $Query; options = $options
        }
        $page.data
        $options['$skipToken'] = $page.'$skipToken'
    } while ($page.'$skipToken')
}

# ---- The site ----

function Test-SiteLocked {
    # Ask for the page the way a stranger would. Locked means "go and sign in".
    param([string] $HostName, [int] $Attempts = 1)

    $handler = New-Object System.Net.Http.HttpClientHandler
    $handler.AllowAutoRedirect = $false
    $client = New-Object System.Net.Http.HttpClient $handler
    try {
        for ($i = 1; $i -le $Attempts; $i++) {
            $open = @('/', '/index.html' | Where-Object {
                    try {
                        $response = $client.GetAsync("https://$HostName$_").GetAwaiter().GetResult()
                        -not ([int]$response.StatusCode -eq 302 -and "$($response.Headers.Location)" -like '*/.auth/login/aad*')
                    }
                    catch { $true } # No answer isn't proof of a lock
                })
            if ($open.Count -eq 0) { return $true }
            if ($i -lt $Attempts) { Start-Sleep -Seconds 15 }
        }
        return $false
    }
    finally { $client.Dispose() }
}

function Get-Build {
    # A new site might not have a build to look up yet, so an error here isn't fatal.
    try { (Invoke-Arm GET "$sitePath/builds/default?$siteApi").properties } catch { $null }
}

function Publish-Page {
    param([string] $Html)

    # Runbooks can't start programs, so the Static Web Apps CLI won't run here.
    # Instead, Azure fetches a zip from a link that works for one hour.
    $name = "page-$([guid]::NewGuid())"
    $folder = Join-Path ([IO.Path]::GetTempPath()) $name
    $zip = "$folder.zip"
    $blob = @{ Container = 'publish'; Blob = "$name.zip"; Context = New-AzStorageContext -StorageAccountName $StorageAccountName -UseConnectedAccount }
    try {
        New-Item -ItemType Directory -Path $folder | Out-Null
        [IO.File]::WriteAllText((Join-Path $folder 'index.html'), $Html)
        [IO.File]::WriteAllText((Join-Path $folder 'staticwebapp.config.json'), $siteConfig)
        Compress-Archive -Path (Join-Path $folder '*') -DestinationPath $zip

        Set-AzStorageBlobContent @blob -File $zip -Force | Out-Null
        $link = New-AzStorageBlobSASToken @blob -Permission r -Protocol HttpsOnly -ExpiryTime (Get-Date).ToUniversalTime().AddHours(1) -FullUri

        $before = (Get-Build).lastUpdatedOn
        Invoke-Arm POST "$sitePath/zipdeploy?$siteApi" @{ properties = @{ appZipUrl = $link; deploymentTitle = 'Estate report' } } | Out-Null

        for ($i = 0; $i -lt 30; $i++) {
            Start-Sleep -Seconds 10
            $build = Get-Build
            if ($build.lastUpdatedOn -ne $before) {
                if ($build.status -eq 'Failed') { throw 'Static Web Apps could not publish the page.' }
                if ($build.status -eq 'Ready') { return }
            }
        }
        throw "The page wasn't published within 5 minutes. Last status: $($build.status)."
    }
    finally {
        Remove-AzStorageBlob @blob -Force -ErrorAction Continue
        Remove-Item $folder, $zip -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ---- The report ----

function Format-Text { param($Text) [System.Net.WebUtility]::HtmlEncode("$Text") }

function New-Page {
    param([string] $Body)
    @"
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Estate report</title>
<style>
body{font:16px/1.5 system-ui,sans-serif;max-width:70rem;margin:2rem auto;padding:0 1rem;color:#1d232b;background:#fff}
table{border-collapse:collapse;width:100%}th,td{text-align:left;vertical-align:top;padding:.5rem;border-bottom:1px solid #ccd3db}
.totals{display:flex;flex-wrap:wrap;gap:2rem;padding:0;list-style:none}.totals b{display:block;font-size:2rem}.bad{color:#a3200d;font-weight:600}
</style></head><body><h1>Estate report</h1>
$Body
</body></html>
"@
}

function New-ReportBody {
    param([object[]] $Machines, [object[]] $Patches, [object[]] $Policies)

    $patchesByVm = @{}
    foreach ($row in $Patches) { $patchesByVm[$row.vmId] = @($row.patches) }
    $policiesByVm = @{}
    foreach ($row in $Policies) { $policiesByVm[$row.vmId] = @($row.policies) }

    $rows = foreach ($vm in $Machines) {
        # No result isn't good news. Keep "nothing missing" and "nobody looked" apart.
        if (-not $vm.checkStatus) { $state = 'Not checked'; $rank = 1; $bad = $true }
        elseif ($vm.checkStatus -notin 'Succeeded', 'CompletedWithWarnings') { $state = 'Check failed'; $rank = 1; $bad = $true }
        elseif ($vm.missing -gt 0) { $state = "$($vm.missing) missing"; $rank = 0; $bad = $true }
        else { $state = 'None missing'; $rank = 2; $bad = $false }

        [pscustomobject]@{
            Vm = $vm; State = $state; Bad = $bad; Rank = $rank; Missing = [int]$vm.missing
            Patches = @($patchesByVm[$vm.vmId] | Where-Object { $_ })
            Policies = @($policiesByVm[$vm.vmId] | Where-Object { $_ })
        }
    }
    $rows = @($rows | Sort-Object Rank, @{ Expression = 'Missing'; Descending = $true }, @{ Expression = { $_.Policies.Count }; Descending = $true }, @{ Expression = { $_.Vm.name } })

    "<p>Created <b>$((Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm')) UTC</b>. If that isn't today, the runbook has stopped working.</p>"
    '<ul class="totals">'
    "<li><b>$($rows.Count)</b> virtual machines</li>"
    "<li><b>$(@($rows | Where-Object Rank -EQ 0).Count)</b> missing security updates</li>"
    "<li><b>$(@($rows | Where-Object Rank -EQ 1).Count)</b> not checked</li>"
    "<li><b>$(@($rows | Where-Object { $_.Policies.Count }).Count)</b> failing a policy</li>"
    '</ul><table><tr><th>VM</th><th>Security updates</th><th>Last check (UTC)</th><th>Policies failed</th></tr>'
    foreach ($row in $rows) {
        $class = if ($row.Bad) { ' class="bad"' } else { '' }
        $list = if ($row.Patches) { "<details><summary>Show updates</summary>$(($row.Patches | ForEach-Object { Format-Text $_ }) -join '<br>')</details>" }
        $policyList = ($row.Policies | ForEach-Object { Format-Text $_ }) -join '<br>'
        "<tr><td>$(Format-Text $row.Vm.name)<br><small>$(Format-Text $row.Vm.resourceGroup), $(Format-Text $row.Vm.os)</small></td>" +
        "<td><span$class>$($row.State)</span>$list</td><td>$(Format-Text $row.Vm.checked)</td><td>$policyList</td></tr>"
    }
    '</table>'
}

$machineQuery = @'
resources
| where type =~ 'microsoft.compute/virtualmachines'
| project vmId = tolower(id), name, resourceGroup, os = tostring(properties.storageProfile.osDisk.osType)
| join kind=leftouter (
    patchassessmentresources
    | where type =~ 'microsoft.compute/virtualmachines/patchassessmentresults'
    | extend counts = properties.availablePatchCountByClassification
    | project vmId = tostring(split(tolower(id), '/patchassessmentresults/')[0]),
        checkStatus = tostring(properties.status),
        missing = coalesce(toint(counts.security), 0) + coalesce(toint(counts.critical), 0),
        checked = format_datetime(todatetime(properties.lastModifiedDateTime), 'yyyy-MM-dd HH:mm')
) on vmId
| project vmId, name, resourceGroup, os, checkStatus, missing, checked
| order by vmId asc
'@

$patchQuery = @'
patchassessmentresources
| where type =~ 'microsoft.compute/virtualmachines/patchassessmentresults/softwarepatches'
| where tostring(properties.classifications) has_any ('Critical', 'Security')
| project vmId = tostring(split(tolower(id), '/patchassessmentresults/')[0]), patch = tostring(properties.patchName)
| summarize patches = make_set(patch, 50) by vmId
| order by vmId asc
'@

$policyQuery = @'
policyresources
| where type =~ 'microsoft.policyinsights/policystates'
| where properties.complianceState =~ 'NonCompliant' and properties.resourceType =~ 'microsoft.compute/virtualmachines'
| project vmId = tolower(tostring(properties.resourceId)), assignmentId = tolower(tostring(properties.policyAssignmentId)), assignmentName = tostring(properties.policyAssignmentName)
| join kind=leftouter (
    policyresources
    | where type =~ 'microsoft.authorization/policyassignments'
    | project assignmentId = tolower(id), displayName = tostring(properties.displayName)
) on assignmentId
| summarize policies = make_set(iff(isempty(displayName), assignmentName, displayName), 50) by vmId
| order by vmId asc
'@

# ---- Run ----

Connect-AzAccount -Identity -Subscription $SubscriptionId | Out-Null
$hostName = (Invoke-Arm GET "$sitePath`?$siteApi").properties.defaultHostname
$emptyPage = New-Page '<p>There is no report yet.</p>'

# Lock first, data second.
if (-not (Test-SiteLocked $hostName)) {
    Write-Output 'The site is not locked yet. Publishing an empty page with the lock.'
    Publish-Page $emptyPage
    if (-not (Test-SiteLocked $hostName -Attempts 20)) { throw 'The site is still open to strangers. The report was not published.' }
}

$machines = @(Search-Graph $machineQuery)
$body = New-ReportBody -Machines $machines -Patches @(Search-Graph $patchQuery) -Policies @(Search-Graph $policyQuery)
Publish-Page (New-Page ($body -join "`n"))

if (-not (Test-SiteLocked $hostName -Attempts 4)) {
    Publish-Page $emptyPage
    throw 'The lock was missing after publishing. The report was replaced with an empty page.'
}
Write-Output "Published a report on $($machines.Count) VMs to https://$hostName"
