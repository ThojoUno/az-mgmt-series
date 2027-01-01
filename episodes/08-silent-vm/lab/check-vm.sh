#!/usr/bin/env bash
# Azure VM control-plane inventory. Does not run commands in the guest or query logs.
set -euo pipefail

if [[ $# != 2 || -z "$1" || -z "$2" ]]; then
  echo 'Usage: check-vm.sh <resource-group> <vm-name>' >&2
  exit 2
fi
: "${AZURE_CONFIG_DIR:?Set AZURE_CONFIG_DIR to the approved test-tenant CLI profile.}"
for tool in az jq; do
  command -v "$tool" >/dev/null || { printf 'Required tool not found: %s\n' "$tool" >&2; exit 2; }
done

incomplete=0
azure() { AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az "$@"; }
arm() { azure rest --method get --url "$1" --output json; }
report() { printf '  %-9s %s\n' "$1" "$2"; }
unknown() { report "$1" "UNKNOWN: $2"; incomplete=1; }

# ARM list operations can return continuation links. Emit all items as JSON lines
# and fail the list as a whole if any page could not be read or parsed.
arm_list() {
  local url="$1" page
  while [[ -n "$url" ]]; do
    page=$(arm "$url") || return 1
    jq -ec '.value | if type == "array" then . else error("Expected a list response") end' <<<"$page" >/dev/null || return 1
    jq -c '.value[]' <<<"$page" || return 1
    url=$(jq -r '(.nextLink // "") | if type == "string" then . else error("Invalid nextLink") end' <<<"$page") || return 1
  done
}

if ! vm_id=$(azure vm show --resource-group "$1" --name "$2" --query id --output tsv) || [[ -z "$vm_id" ]]; then
  unknown VM 'could not resolve the VM in this subscription; check scope and read access.'
  exit 1
fi
printf '%s\n%s\n' 'Azure control-plane inventory (not a health verdict)' "$vm_id"

compute_api=2025-04-01
vm_model_read=0
if vm=$(arm "$vm_id?api-version=$compute_api&\$expand=instanceView") && jq -e '.properties | type == "object"' <<<"$vm" >/dev/null; then
  vm_model_read=1
  power=$(jq -r '[.properties.instanceView.statuses[]?.code | strings | select(startswith("PowerState/"))][0] // empty' <<<"$vm")
  if [[ -n "$power" ]]; then
    report Agent "VM power: $power (Azure instance view)."
  else
    unknown Agent 'VM power not returned in Azure instance view.'
  fi
  report Identity "VM identity type: $(jq -r '(.identity | objects | .type | strings) // "None reported"' <<<"$vm"). Guest sign-in not tested."
else
  unknown VM 'could not read VM model and instance view; power and identity are unknown.'
fi

if extensions=$(arm_list "$vm_id/extensions?api-version=$compute_api"); then
  agents=$(jq -rc 'select(.properties.publisher == "Microsoft.Azure.Monitor" and (.properties.type == "AzureMonitorLinuxAgent" or .properties.type == "AzureMonitorWindowsAgent")) | .properties' <<<"$extensions")
  if [[ -z "$agents" ]]; then
    report Agent 'No AMA extension found in the Azure model.'
  else
    while IFS= read -r agent; do
      kind=$(jq -r '.type' <<<"$agent")
      state=$(jq -r '.provisioningState | strings' <<<"$agent")
      if [[ -n "$state" ]]; then
        report Agent "$kind extension $state (provisioning only; does not determine guest or ingestion health)."
      else
        unknown Agent "$kind extension provisioning state not returned."
      fi
      auth=$(jq -c '.settings.authentication.managedIdentity // null' <<<"$agent")
      if [[ "$auth" == null ]]; then
        report Identity 'No explicit managed-identity selector in the AMA extension settings.'
      else
        selector=$(jq -r 'objects | ."identifier-name" | strings' <<<"$auth")
        id=$(jq -r 'objects | ."identifier-value" | strings' <<<"$auth")
        case "$selector" in
          mi_res_id) id_field=key ;;
          client_id) id_field=clientId ;;
          object_id) id_field=principalId ;;
          *) id_field='' ;;
        esac
        if [[ -z "$id_field" || -z "$id" || "$vm_model_read" != 1 ]]; then
          unknown Identity 'could not compare the AMA identity selector to the VM model.'
        elif ! matches=$(jq -r --arg id "$id" --arg field "$id_field" '
          ((.identity | objects) // {}) as $identity
          | $identity.userAssignedIdentities as $assigned
          | if ($assigned | type) == "object" then
              ($assigned | if $field == "key" then keys else [.[] | .[$field]? // null] end) as $ids
              # A match is conclusive even when another entry lacks its ID.
              | if any($ids[] | strings; ascii_downcase == ($id | ascii_downcase)) then true
                elif any($ids[]; type != "string" or . == "") then "unknown"
                else false end
            elif $assigned == null and ($identity.type == "None" or $identity.type == "SystemAssigned") then false
            else "unknown" end' <<<"$vm"); then
          unknown Identity 'could not read the assigned identities.'
        else
          case "$matches" in
            true) report Identity "AMA names $id; matches an identity on the VM model." ;;
            false) report Identity "AMA names $id; not assigned on the VM model." ;;
            *) unknown Identity "AMA names $id, but the VM model lacks identity metadata needed to compare $selector." ;;
          esac
        fi
      fi
    done <<<"$agents"
  fi
else
  unknown Agent 'could not list VM extensions.'
fi

# A DCE-only association is configuration, not another DCR or destination.
monitor_api=2024-03-11
if associations=$(arm_list "$vm_id/providers/Microsoft.Insights/dataCollectionRuleAssociations?api-version=$monitor_api"); then
  if [[ -z "$associations" ]]; then
    report Rule 'No data collection rule or endpoint associations returned for this VM.'
  else
    while IFS= read -r association; do
      name=$(jq -r '.name // .id // "(unnamed association)"' <<<"$association")
      endpoint=$(jq -r '.properties.dataCollectionEndpointId // empty' <<<"$association")
      rule=$(jq -r '.properties.dataCollectionRuleId // empty' <<<"$association")
      [[ -z "$endpoint" ]] || report Rule "$name -> DCE $endpoint"
      if [[ -n "$rule" ]]; then
        report Rule "$name -> DCR $rule"
        if dcr=$(arm "$rule?api-version=$monitor_api") &&
          destinations=$(jq -ec '.properties.destinations | select(type == "object" and length > 0)' <<<"$dcr"); then
          report Rule "Declared destinations: $destinations"
        else
          unknown Rule "destinations for ${rule##*/} (DCR unreadable or destinations not returned)."
        fi
      elif [[ -z "$endpoint" ]]; then
        unknown Rule "no DCR or DCE ID returned for $name."
      fi
    done <<<"$associations"
  fi
else
  unknown Rule 'could not list all associations; destination inventory is incomplete.'
fi

report Network 'Guest connectivity not tested.'
report Data 'Ingestion not checked. Query recent AMA Heartbeat and the expected Event or Syslog in the intended workspace.'
exit "$incomplete"
