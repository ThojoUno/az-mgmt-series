#!/usr/bin/env bash
# Finds the first broken link between a VM and its Log Analytics workspace. Changes nothing.
# Usage: ./check-vm.sh <resource-group> <vm-name>
set -euo pipefail

resource_group="${1:?Usage: check-vm.sh <resource-group> <vm-name>}"
vm_name="${2:?Usage: check-vm.sh <resource-group> <vm-name>}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
first_break=""

arm() { az rest --method get --url "$1" --query "$2" --output tsv; }
ok() { printf '  %-10s ok     %s\n' "$1" "$2"; }
bad() { printf '  %-10s BREAK  %s\n' "$1" "$2"; first_break="${first_break:-$1: $3}"; }
lower() { tr '[:upper:]' '[:lower:]'; }
finish() {
  echo
  echo "First break: ${first_break:-none found. Check that the rule collects the data you expect.}"
  exit 0
}

vm_id="$(az vm show --resource-group "$resource_group" --name "$vm_name" --query id --output tsv)"
echo "$vm_name"

# 1. Agent -------------------------------------------------------------------------------
IFS='|' read -r power region os < <(arm "$vm_id?api-version=2025-04-01&\$expand=instanceView" \
  "join('|', [properties.instanceView.statuses[?starts_with(code, 'PowerState/')].code | [0] || 'unknown', location, properties.storageProfile.osDisk.osType])")
if [[ "$power" != PowerState/running ]]; then bad Agent "the VM isn't running ($power)" "start the VM"; finish; fi

agent="$(arm "$vm_id/extensions?api-version=2025-04-01" \
  "value[?properties.publisher=='Microsoft.Azure.Monitor' && starts_with(properties.type, 'AzureMonitor')].join('|', [properties.provisioningState, properties.settings.authentication.managedIdentity.\"identifier-name\" || 'none', properties.settings.authentication.managedIdentity.\"identifier-value\" || 'none']) | [0]")"
if [[ -z "$agent" || "$agent" == None ]]; then bad Agent "not installed" "install the Azure Monitor Agent"; finish; fi
IFS='|' read -r state id_type id_value <<<"$agent"
if [[ "$state" == Succeeded ]]; then ok Agent "extension $state"; else bad Agent "extension $state" "read the extension's error in the portal"; fi

# 2. Identity ----------------------------------------------------------------------------
case "$id_type" in
  mi_res_id) field="keys(@)" ;;
  client_id) field="values(@)[].clientId" ;;
  object_id) field="values(@)[].principalId" ;;
  *) field="" ;;
esac
identities='(identity.userAssignedIdentities || `{}`)'
if [[ -n "$field" ]]; then
  # The agent asks for one identity by name, so that one has to be on the VM.
  on_vm="$(arm "$vm_id?api-version=2025-04-01" "$identities | $field" | lower)"
  if grep -Fxq -- "$(lower <<<"$id_value")" <<<"$on_vm"; then
    ok Identity "${id_value##*/}"
  else
    bad Identity "the agent wants ${id_value##*/}, which isn't on the VM" "assign ${id_value##*/} to the VM"
  fi
else
  id_kind="$(arm "$vm_id?api-version=2025-04-01" "identity.type || 'None'")"
  if [[ "$id_kind" == None ]]; then bad Identity "the VM has none" "give the VM a managed identity"; else ok Identity "$id_kind"; fi
fi

# 3. Rule --------------------------------------------------------------------------------
rule_ids="$(arm "$vm_id/providers/Microsoft.Insights/dataCollectionRuleAssociations?api-version=2024-03-11" \
  "value[?properties.dataCollectionRuleId].properties.dataCollectionRuleId")"
workspace=none
if [[ -z "$rule_ids" ]]; then
  bad Rule "no data collection rule is associated" "associate a data collection rule"
else
  ok Rule "$(sed 's|.*/||' <<<"$rule_ids" | paste -sd ' ' -)"
  workspace="$(arm "$(head -n 1 <<<"$rule_ids")?api-version=2024-03-11" "properties.destinations.logAnalytics[0].workspaceId || 'none'")"
fi

# 4. Network, tested from inside the VM --------------------------------------------------
if [[ "$os" != Linux ]]; then
  echo "  Network    skip   the inside checks are for Linux"
  first_break="${first_break:-none found from outside. Now use the Windows table in the lab guide}"
  finish
fi
inside="$(az vm run-command invoke --resource-group "$resource_group" --name "$vm_name" --command-id RunShellScript \
  --scripts "@$here/inside.sh" --parameters "$id_type" "$id_value" "$region" "$workspace" --query "value[0].message" --output tsv)"
value() { sed -n "s/^$1=//p" <<<"$inside" | head -n 1; }
if [[ -z "$(value service)$(value control)" ]]; then echo "  Network    ?      Run Command returned nothing. Try again. It also needs outbound 443 to Azure." >&2; exit 1; fi

if [[ "$(value control)" == open ]]; then ok Network "can fetch rules"; else bad Network "can't reach $region.handler.control.monitor.azure.com" "allow outbound 443 to Azure Monitor"; fi
case "$(value ingest)" in
  open) ok Network "can send data" ;;
  blocked) bad Network "can't reach the workspace's ingestion endpoint" "allow outbound 443 to Azure Monitor" ;;
esac

echo "  Inside the VM: service $(value service), token request $(value token), rule files $(value rules)"
if [[ "$(value service)" != active ]]; then first_break="${first_break:-Agent: the service is $(value service). Restart azuremonitoragent and read its log}"; fi
if [[ "$(value token)" != 200 ]]; then first_break="${first_break:-Identity: the token request returned $(value token). Check the identity on the VM}"; fi
if [[ "$(value rules)" == 0 ]]; then first_break="${first_break:-Agent: everything it needs is there, but it has no rule files yet. Wait 5 minutes, then restart it}"; fi
finish
