<#
.SYNOPSIS
  Publishes a private web page that lists VMs with missing updates or failed policies.
.DESCRIPTION
  Runs in Azure Automation as the account's managed identity. It needs Reader on the subscription
  and Website Contributor on the App Service app.

  The page names machines and their missing updates, so the script checks that the site is locked
  before it publishes the report, and again afterwards. Works in PowerShell 5.1 and 7.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [Parameter(Mandatory)] [string] $ResourceGroupName,
    [Parameter(Mandatory)] [string] $SiteName
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Net.Http

$sitePath = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroupName/providers/Microsoft.Web/sites/$SiteName"
$siteApi = 'api-version=2024-11-01'

# Tells browsers not to keep a copy, and not to run anything.
$webConfig = @'
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <system.webServer>
    <httpProtocol>
      <customHeaders>
        <add name="Cache-Control" value="no-store" />
        <add name="Content-Security-Policy" value="default-src 'none'; style-src 'unsafe-inline'; frame-ancestors 'none'" />
        <add name="X-Robots-Tag" value="noindex" />
      </customHeaders>
    </httpProtocol>
  </system.webServer>
</configuration>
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

function Test-GroupRule {
    # Half one: does the site only accept one tenant, and only people in a group?
    $auth = (Invoke-Arm GET "$sitePath/config/authsettingsV2?$siteApi").properties
    $entra = $auth.identityProviders.azureActiveDirectory
    $groups = @($entra.validation.defaultAuthorizationPolicy.allowedPrincipals.groups | Where-Object { $_ })

    [bool]($auth.platform.enabled -and $auth.globalValidation.requireAuthentication -and
        -not @($auth.globalValidation.excludedPaths | Where-Object { $_ }).Count -and
        $entra.registration.openIdIssuer -like "*$tenantId*" -and $groups.Count)
}

function Test-StrangerBlocked {
    # Half two: ask for the page the way a stranger would. They should be told to sign in.
    param([int] $Attempts = 4)

    $handler = New-Object System.Net.Http.HttpClientHandler
    $handler.AllowAutoRedirect = $false
    $client = New-Object System.Net.Http.HttpClient $handler
    try {
        for ($i = 1; $i -le $Attempts; $i++) {
            $open = @('/', '/index.html' | Where-Object {
                    try {
                        $response = $client.GetAsync("https://$hostName$_").GetAwaiter().GetResult()
                        $signIn = "$($response.Headers.Location)" -match "^https://login\.(microsoftonline\.com|windows\.net)/$tenantId/|/\.auth/login/aad"
                        -not ([int]$response.StatusCode -eq 401 -or ([int]$response.StatusCode -eq 302 -and $signIn))
                    }
                    catch { $true } # No answer isn't proof of a lock
                })
            if ($open.Count -eq 0) { return $true }
            if ($i -lt $Attempts) { Start-Sleep -Seconds 15 } # A free site can be slow to wake up
        }
        return $false
    }
    finally { $client.Dispose() }
}

function Publish-Page {
    param([string] $Html)

    $folder = Join-Path ([IO.Path]::GetTempPath()) "page-$([guid]::NewGuid())"
    $zip = "$folder.zip"
    try {
        New-Item -ItemType Directory -Path $folder | Out-Null
        [IO.File]::WriteAllText((Join-Path $folder 'index.html'), $Html)
        [IO.File]::WriteAllText((Join-Path $folder 'web.config'), $webConfig)
        Compress-Archive -Path (Join-Path $folder '*') -DestinationPath $zip

        # Newer versions of Az return the token as a SecureString. This handles both.
        $token = (Get-AzAccessToken -ResourceUrl 'https://management.azure.com').Token
        $token = (New-Object System.Net.NetworkCredential '', $token).Password
        Invoke-RestMethod -Method Post -Uri "https://$publishHost/api/publish?type=zip&clean=true" -InFile $zip `
            -ContentType 'application/octet-stream' -Headers @{ Authorization = "Bearer $token" } -UseBasicParsing | Out-Null
    }
    finally { Remove-Item $folder, $zip -Recurse -Force -ErrorAction SilentlyContinue }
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
$tenantId = (Get-AzContext).Tenant.Id
$site = (Invoke-Arm GET "$sitePath`?$siteApi").properties
$hostName = $site.defaultHostName
$publishHost = ($site.hostNameSslStates | Where-Object hostType -EQ 'Repository').name

function Assert-Locked {
    $problem = if (-not (Test-GroupRule)) { 'The site does not limit access to a group.' }
    elseif (-not (Test-StrangerBlocked)) { 'The site does not ask strangers to sign in.' }
    if (-not $problem) { return }

    # An older report could still be up, so take that down too.
    Publish-Page (New-Page '<p>The report was removed because the site was not locked.</p>')
    throw "$problem The report was removed."
}

Assert-Locked # Lock first, data second
$machines = @(Search-Graph $machineQuery)
$body = New-ReportBody -Machines $machines -Patches @(Search-Graph $patchQuery) -Policies @(Search-Graph $policyQuery)
Publish-Page (New-Page ($body -join "`n"))

Assert-Locked
Write-Output "Published a report on $($machines.Count) VMs to https://$hostName"
