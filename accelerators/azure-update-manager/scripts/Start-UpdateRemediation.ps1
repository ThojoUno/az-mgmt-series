<#
.SYNOPSIS
  Creates remediation tasks so machines that already exist join their patch ring.
.DESCRIPTION
  Azure Policy only acts on new or updated machines by itself. Run this after deploying the
  accelerator with policyEnforcementMode set to Default. Remediation changes the patch settings
  of existing VMs and attaches them to a schedule that can reboot them.
.EXAMPLE
  ./Start-UpdateRemediation.ps1 -SubscriptionId <id> -AssignmentName aum-ring-dev -WhatIf
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)] [guid] $SubscriptionId,
    [Parameter(Mandatory)] [string[]] $AssignmentName
)

$ErrorActionPreference = 'Stop'

foreach ($name in $AssignmentName) {
    if ($PSCmdlet.ShouldProcess("subscription $SubscriptionId", "Remediate policy assignment '$name'")) {
        $stamp = Get-Date -Format 'yyyyMMddHHmmss'
        az policy remediation create `
            --name "$name-$stamp" `
            --policy-assignment $name `
            --subscription $SubscriptionId `
            --resource-discovery-mode ReEvaluateCompliance `
            --output table
        if ($LASTEXITCODE -ne 0) { throw "Remediation for '$name' failed (az exit code $LASTEXITCODE)." }
    }
}
