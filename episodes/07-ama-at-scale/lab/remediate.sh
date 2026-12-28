#!/usr/bin/env bash
# Brings VMs that existed before the policy into line. One task per policy, in order, waiting for each.
# The identity goes first because the agent is configured to sign in with it.
set -euo pipefail

resource_group="${1:-rg-ep07-ama-policy}"
timeout_minutes="${TIMEOUT_MINUTES:-60}"

remediate() {
  local assignment="$1" reference="${2:-}" name state
  name="${reference:-$assignment}-$(date +%Y%m%d%H%M%S)"
  local args=(--resource-group "$resource_group" --policy-assignment "$assignment" --name "$name"
    --resource-discovery-mode ReEvaluateCompliance --output none)
  # An initiative holds several policies, so the task has to say which one.
  if [[ -n "$reference" ]]; then args+=(--definition-reference-id "$reference"); fi

  echo "Starting ${reference:-$assignment}"
  az policy remediation create "${args[@]}"

  local deadline=$((SECONDS + timeout_minutes * 60))
  while true; do
    state="$(az policy remediation show --resource-group "$resource_group" --name "$name" --query provisioningState --output tsv)"
    case "$state" in
      Succeeded | Complete) break ;;
      Failed | Canceled) echo "Task $name ended as $state." >&2; exit 1 ;;
    esac
    if ((SECONDS >= deadline)); then echo "Task $name is still $state after $timeout_minutes minutes." >&2; exit 1; fi
    sleep "${POLL_SECONDS:-30}"
  done

  # By default a task can finish even when every deployment in it failed, so check the count too.
  local counts fixed failed
  counts="$(az policy remediation show --resource-group "$resource_group" --name "$name" \
    --query "[deploymentStatus.successfulDeployments, deploymentStatus.failedDeployments]" --output tsv)"
  { read -r fixed; read -r failed; } <<<"$counts"
  echo "  fixed: $fixed, failed: $failed"
  if [[ "$failed" != "0" ]]; then echo "Open task $name in Policy > Remediation to see the error." >&2; exit 1; fi
}

# These are the Windows steps, because the lab's older VM runs Windows. For Linux, swap in
# DeployAzureMonitoringAgentLinuxVMWithUAI, DataCollectionRuleAssociation_Linux and ep07-linux-syslog.
remediate ep07-agent AddUserAssignedManagedIdentity_VM
remediate ep07-agent deployAzureMonitoringAgentWindowsVMWithUAI
remediate ep07-agent DataCollectionRuleAssociation_Windows
remediate ep07-windows-events
