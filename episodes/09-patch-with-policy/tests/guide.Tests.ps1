BeforeAll {
    $bash = (Get-Command bash -CommandType Application | Select-Object -First 1).Source
    $guide = Get-Content (Join-Path $PSScriptRoot '../README.md') -Raw
    $blocks = [regex]::Matches($guide, '(?ms)^```bash\r?\n(.*?)^```') | ForEach-Object { $_.Groups[1].Value }
    $scope = $blocks | Where-Object { $_ -match 'ep09_check_scope\(\)' }
    $preview = $blocks | Where-Object { $_ -match 'what-if --name ep09-schedules' -and $_ -notmatch 'policyEnforcementMode=Default' }
    $enforce = $blocks | Where-Object { $_ -match 'what-if --name ep09-schedules' -and $_ -match 'policyEnforcementMode=Default' }
    $scan = $blocks | Where-Object { $_ -match 'policy state trigger-scan' }
    $remediate = $blocks | Where-Object { $_ -match 'policy remediation create' }
    $actions = @(
        $preview -replace 'what-if', 'validate'; $preview; $preview -replace 'what-if', 'create'
        $scan
        $enforce -replace 'what-if', 'validate'; $enforce; $enforce -replace 'what-if', 'create'
        $remediate
    )

    function Invoke-Guide([string]$Setup) {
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
az() {
  [[ "$AZURE_CONFIG_DIR" == /fictional/ep09-cli ]] || return 90
  case "$*" in
    'account show --query id --output tsv') printf '%s\n' "$ACCOUNT" ;;
    'vm list '*)
      [[ "$*" == *"--subscription $SUB"* && "$*" == *"--resource-group rg-example-workload"* ]] || return 91
      [[ "${LIST_FAILURE:-0}" == 0 ]] || return 92
      printf '%s\t%s\n' "$ROOT/providers/microsoft.compute/virtualmachines/linux-example" 'Linux' \
        "$ROOT/providers/microsoft.compute/virtualmachines/windows-example" "${WIN_OS:-Windows}"
      if [[ -n "${EXTRA_VM:-}" ]]; then
        printf '%s\tLinux\n' "$ROOT/providers/Microsoft.Compute/virtualMachines/extra-example"
      fi ;;
    'deployment group '*|'policy state trigger-scan '*|'policy remediation create '*) printf 'OPERATION %s\n' "$*" ;;
    *) printf 'Unexpected mocked az call: %s\n' "$*" >&2; return 93 ;;
  esac
}
'@
            $Setup
            $scope
            $actions
        ) -join "`n"
        @($script | & $bash --noprofile --norc 2>&1) | Where-Object { $_ -like 'OPERATION *' }
    }
}

Describe 'Scheduling guide uses exactly the approved handoff scopes' {
    It 'pins validation, preview, deployment and remediation to the selected existing scope' {
        $calls = @(Invoke-Guide '')
        $calls.Count | Should -Be 8
        $calls | ForEach-Object {
            $_ | Should -Match '--resource-group rg-example-workload( |$)'
            $_ | Should -Match '--subscription 00000000-0000-0000-0000-000000000001( |$)'
        }
        $calls[0] | Should -Match 'deployment group validate --name ep09-schedules'
        $calls[1] | Should -Match 'deployment group what-if --name ep09-schedules'
        $calls[2] | Should -Match 'deployment group create --name ep09-schedules'
        $calls[2] | Should -Not -Match 'policyEnforcementMode=Default'
        $calls[3] | Should -Match 'policy state trigger-scan'
        $calls[4] | Should -Match 'deployment group validate .*policyEnforcementMode=Default'
        $calls[5] | Should -Match 'deployment group what-if .*policyEnforcementMode=Default'
        $calls[6] | Should -Match 'deployment group create .*policyEnforcementMode=Default'
        $calls[7] | Should -Match '--policy-assignment /subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-example-workload/providers/Microsoft.Authorization/policyAssignments/ep09-patch-dev( |$)'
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
        @(Invoke-Guide $Setup).Count | Should -Be 0
    }
}
