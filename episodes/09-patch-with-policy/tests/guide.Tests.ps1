BeforeAll {
    $bash = (Get-Command bash -CommandType Application | Select-Object -First 1).Source
    $guide = Get-Content (Join-Path $PSScriptRoot '../README.md') -Raw
    $blocks = [regex]::Matches($guide, '(?ms)^```bash\r?\n(.*?)^```') | ForEach-Object { $_.Groups[1].Value }
    $scope = $blocks | Where-Object { $_ -match 'ep09_check_scope\(\)' }
    $preview = $blocks | Where-Object { $_ -match 'what-if --name ep09-schedules' -and $_ -notmatch 'policyEnforcementMode=Default' }
    $enforce = $blocks | Where-Object { $_ -match 'what-if --name ep09-schedules' -and $_ -match 'policyEnforcementMode=Default' }
    $access = $blocks | Where-Object { $_ -match 'ep09_access\(\)' }
    $approvalFence = $blocks | Where-Object { $_ -match '^EP09_APPROVED_RG_ID=' }
    # Independent preview evidence, with different letter casing from the live lookups.
    $approvedRG = '/SUBSCRIPTIONS/00000000-0000-0000-0000-000000000001/RESOURCEGROUPS/RG-EXAMPLE-WORKLOAD'
    $approvedDev = '00000000-0000-0000-0000-00000000000A'
    $approvedProd = '00000000-0000-0000-0000-00000000000B'
    $approvalRefusal = '(?m)^Stop: the approved access tuple is missing or differs'
    $apply = $approvalFence.Replace('<approved full resource group ID>', $approvedRG).
        Replace('<approved dev policy principal ID>', $approvedDev).
        Replace('<approved prod policy principal ID>', $approvedProd)
    $scan = $blocks | Where-Object { $_ -match 'policy state trigger-scan' }
    $remediate = $blocks | Where-Object { $_ -match 'policy remediation create' }
    $actions = @(
        $preview -replace 'what-if', 'validate'; $preview; $preview -replace 'what-if', 'create'
        $access; $apply
        $scan
        $enforce -replace 'what-if', 'validate'; $enforce; $enforce -replace 'what-if', 'create'
        $remediate
    )

    function Invoke-Guide([string]$Setup, [string[]]$Steps = $actions) {
        # Replace Azure CLI in the subprocess; an unexpected call fails without using real Azure.
        $script = @(
            @'
export AZURE_CONFIG_DIR=/fictional/ep09-cli
PATH=/fictional/no-tools
RG=rg-example-workload
WIN_VM=windows-example
LINUX_VM=linux-example
SUB=00000000-0000-0000-0000-000000000001
ROOT="/subscriptions/$SUB/resourceGroups/$RG"
WIN_ID="$ROOT/providers/Microsoft.Compute/virtualMachines/$WIN_VM"
LINUX_ID="$ROOT/providers/Microsoft.Compute/virtualMachines/$LINUX_VM"
ACCOUNT="$SUB"
unset EP09_APPROVED_RG_ID EP09_APPROVED_DEV_PRINCIPAL EP09_APPROVED_PROD_PRINCIPAL
az() {
  [[ "$AZURE_CONFIG_DIR" == /fictional/ep09-cli ]] || return 90
  case "$*" in
    'account show --query id --output tsv') printf '%s\n' "$ACCOUNT" ;;
    'vm list '*)
      [[ "$*" == *"--subscription $SUB"* && "$*" == *"--resource-group $RG"* ]] || return 91
      [[ "${LIST_FAILURE:-0}" == 0 ]] || return 92
      printf '%s\t%s\n' "$ROOT/providers/microsoft.compute/virtualmachines/linux-example" 'Linux' \
        "$ROOT/providers/microsoft.compute/virtualmachines/windows-example" "${WIN_OS:-Windows}"
      if [[ -n "${EXTRA_VM:-}" ]]; then
        printf '%s\tLinux\n' "$ROOT/providers/Microsoft.Compute/virtualMachines/extra-example"
      fi ;;
    'rest --method get '*)
      [[ "$*" == *"--subscription $SUB"* && "$*" == *"$ROOT/providers/Microsoft.Authorization/policyAssignments/ep09-patch-"* ]] || return 94
      [[ "$*" == *"identity.type == 'SystemAssigned' && properties.enforcementMode == 'DoNotEnforce'"* ]] || return 96
      case "$*" in
        *'/ep09-patch-dev?api-version='*) printf '%s\n' "${LIVE_DEV_PRINCIPAL-00000000-0000-0000-0000-00000000000a}" ;;
        *'/ep09-patch-prod?api-version='*) printf '%s\n' "${LIVE_PROD_PRINCIPAL-00000000-0000-0000-0000-00000000000b}" ;;
        *) return 95 ;;
      esac ;;
    'deployment group '*|'policy state trigger-scan '*|'policy remediation create '*) printf 'OPERATION %s\n' "$*" ;;
    *) printf 'Unexpected mocked az call: %s\n' "$*" >&2; return 93 ;;
  esac
}
'@
            $Setup
            $scope
            $Steps
        ) -join "`n"
        $lines = @($script | & $bash --noprofile --norc 2>&1 | ForEach-Object { [string]$_ })
        [pscustomobject]@{
            ExitCode = $LASTEXITCODE
            Lines = $lines
            Calls = @($lines | Where-Object { $_ -like 'OPERATION *' })
        }
    }
}

Describe 'Scheduling guide uses exactly the approved handoff scopes' {
    It 'pins validation, preview, deployment and remediation to the selected existing scope' {
        $calls = (Invoke-Guide '').Calls
        $calls.Count | Should -Be 12
        $calls | ForEach-Object {
            $_ | Should -Match '--resource-group rg-example-workload( |$)'
            $_ | Should -Match '--subscription 00000000-0000-0000-0000-000000000001( |$)'
        }
        $calls[0] | Should -Match 'deployment group validate --name ep09-schedules'
        $calls[1] | Should -Match 'deployment group what-if --name ep09-schedules'
        $calls[2] | Should -Match 'deployment group create --name ep09-schedules'
        $calls[2] | Should -Not -Match 'policyEnforcementMode=Default'
        $calls[3] | Should -Match 'deployment group validate --name ep09-access'
        $calls[4] | Should -Match 'deployment group what-if --name ep09-access'
        $calls[5] | Should -Match 'deployment group validate --name ep09-access'
        $calls[6] | Should -Match 'deployment group create --name ep09-access'
        $calls[3..6] | ForEach-Object {
            $_ | Should -Match '--template-file lab/access.bicep'
            $_ | Should -Match '--parameters devPrincipalId=00000000-0000-0000-0000-00000000000a prodPrincipalId=00000000-0000-0000-0000-00000000000b'
        }
        $calls[7] | Should -Match 'policy state trigger-scan'
        $calls[8] | Should -Match 'deployment group validate .*policyEnforcementMode=Default'
        $calls[9] | Should -Match 'deployment group what-if .*policyEnforcementMode=Default'
        $calls[10] | Should -Match 'deployment group create .*policyEnforcementMode=Default'
        $calls[11] | Should -Match '--policy-assignment /subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-example-workload/providers/Microsoft.Authorization/policyAssignments/ep09-patch-dev( |$)'
    }

    It 'defaults to a preview and prints the exact private access tuple' {
        $result = Invoke-Guide '' -Steps @($access)
        $result.ExitCode | Should -Be 0
        $result.Calls.Count | Should -Be 2
        $result.Calls[0] | Should -Match 'validate --name ep09-access'
        $result.Calls[1] | Should -Match 'what-if --name ep09-access'
        $result.Lines | Should -Contain '  Resource group ID: /subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-example-workload'
        $result.Lines | Should -Contain '  Dev principal ID: 00000000-0000-0000-0000-00000000000a'
        $result.Lines | Should -Contain '  Prod principal ID: 00000000-0000-0000-0000-00000000000b'
        $result.Lines | Should -Contain '  Role: Contributor'
    }

    It 'applies only after explicit opt-in with matching approved IDs regardless of case' {
        $result = Invoke-Guide '' -Steps @($access, $apply)
        $result.ExitCode | Should -Be 0
        $result.Calls.Count | Should -Be 4
        $result.Calls[1] | Should -Match 'what-if --name ep09-access'
        $result.Calls[2] | Should -Match 'validate --name ep09-access'
        $result.Calls[3] | Should -Match 'create --name ep09-access'
    }

    It 'blocks access apply when the <Ring> identity rotates after preview' -ForEach @(
        @{ Ring = 'dev'; Rotation = 'LIVE_DEV_PRINCIPAL=00000000-0000-0000-0000-00000000000c' }
        @{ Ring = 'prod'; Rotation = 'LIVE_PROD_PRINCIPAL=00000000-0000-0000-0000-00000000000c' }
    ) {
        $result = Invoke-Guide '' -Steps @($access, $Rotation, $apply)
        $result.ExitCode | Should -Be 1
        $result.Calls.Count | Should -Be 2
        $result.Calls[1] | Should -Match 'what-if --name ep09-access'
        ($result.Lines -join "`n") | Should -Match $approvalRefusal
    }

    It 'blocks access apply without the approved <Field>' -ForEach @(
        @{ Field = 'resource group ID'; ApprovedVariable = 'approvedRG' }
        @{ Field = 'dev principal ID'; ApprovedVariable = 'approvedDev' }
        @{ Field = 'prod principal ID'; ApprovedVariable = 'approvedProd' }
    ) {
        $missingApproval = $apply.Replace((Get-Variable -Name $ApprovedVariable -ValueOnly), '')
        $result = Invoke-Guide '' -Steps @($access, $missingApproval)
        $result.ExitCode | Should -Be 1
        $result.Calls.Count | Should -Be 2
        $result.Calls[1] | Should -Match 'what-if --name ep09-access'
        ($result.Lines -join "`n") | Should -Match $approvalRefusal
    }

    It 'blocks access apply when the selected workload scope changes after preview' {
        $reselect = @'
RG=rg-other-example
ROOT="/subscriptions/$SUB/resourceGroups/$RG"
WIN_ID="$ROOT/providers/Microsoft.Compute/virtualMachines/$WIN_VM"
LINUX_ID="$ROOT/providers/Microsoft.Compute/virtualMachines/$LINUX_VM"
'@
        $result = Invoke-Guide '' -Steps @($access, $reselect, 'ep09_check_scope || exit 97', $apply)
        $result.ExitCode | Should -Be 1
        $result.Calls.Count | Should -Be 2
        $result.Calls[1] | Should -Match 'what-if --name ep09-access'
        ($result.Lines -join "`n") | Should -Match $approvalRefusal
    }

    It 'blocks the grant preview and apply for a <Reason> principal ID' -ForEach @(
        @{ Reason = 'missing'; Setup = "LIVE_PROD_PRINCIPAL=''" }
        @{ Reason = 'malformed'; Setup = 'LIVE_PROD_PRINCIPAL=not-a-guid' }
        @{ Reason = 'duplicate regardless of case'; Setup = 'LIVE_PROD_PRINCIPAL=00000000-0000-0000-0000-00000000000A' }
        @{ Reason = 'zero'; Setup = 'LIVE_PROD_PRINCIPAL=00000000-0000-0000-0000-000000000000' }
    ) {
        @((Invoke-Guide $Setup).Calls | Where-Object { $_ -match '--name ep09-access' }).Count | Should -Be 0
    }

    It 'does not use fixed workload names in the guide or recording checklist' {
        $guide | Should -Not -Match 'rg-ep06-ama-dcr|vm-ep06-(win|linux)'
        Get-Content (Join-Path $PSScriptRoot '../script.md') -Raw | Should -Not -Match 'rg-ep06-ama-dcr|vm-ep06-(win|linux)'
    }

    It 'blocks all operations when <Reason>' -ForEach @(
        @{ Reason = 'the handoff RG does not match the VM IDs'; Setup = 'RG=rg-unapproved-example' }
        @{ Reason = 'the active subscription differs'; Setup = 'ACCOUNT=00000000-0000-0000-0000-000000000002' }
        @{ Reason = 'a VM name does not match its full ID'; Setup = 'LINUX_VM=unapproved-example' }
        @{ Reason = 'a VM ID is missing'; Setup = 'unset WIN_ID' }
        @{ Reason = 'the CLI profile is missing'; Setup = 'unset AZURE_CONFIG_DIR' }
        @{ Reason = 'the VM inventory cannot be read'; Setup = 'LIST_FAILURE=1' }
        @{ Reason = 'a third VM exists in the RG'; Setup = 'EXTRA_VM=1' }
        @{ Reason = 'a VM OS does not match the handoff'; Setup = 'WIN_OS=Linux' }
    ) {
        (Invoke-Guide $Setup).Calls.Count | Should -Be 0
    }
}
