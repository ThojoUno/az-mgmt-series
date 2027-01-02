# Episode 9: Schedule Azure VM patching with Azure Policy

Azure Landing Zones (ALZ) owns periodic assessment. This lab adds two opt-in installation schedules to the existing test workload used in Episodes 6–8. It does not deploy VMs, networking, assessment policy or alerts. See the [platform handoff](../../docs/platform-handoff.md), [recording script](script.md) and [video description](description.md).

**Status:** Stage 1 validation and what-if passed on the test landing zone with both VMs untagged; Azure proposed two schedules and two non-enforcing policies. Assessment and coverage queries were exercised read-only. Stage 1 was not deployed; the Stage 2 preview, policy behavior, and live patch run remain unverified.

## Before you start

- [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload) from Episode 7. Use that same `RG`, `WIN_VM`, `LINUX_VM`, `WIN_ID` and `LINUX_ID` in the approved test landing-zone subscription from Episodes 4 and 5. If the VMs are missing or no longer approved, stop; don't recreate them or substitute another resource group. Never use production. `prod` is only a ring label in this lab.
- Use a current Azure CLI with Bicep. Run the examples in one Bash session from this episode directory with the dedicated test `AZURE_CONFIG_DIR`. Before any changes, compare the active tenant and subscription with the private handoff as shown in the selection steps. Use that same test context in the portal. Check that `Microsoft.Maintenance` and `Microsoft.PolicyInsights` are registered, and that you are allowed to deploy in the lab resource group and create policy and RBAC assignments there (for example, Owner on the lab resource group).
- This can **install patches and reboot** an opted-in VM. Keep it up only as long as needed. Update Manager itself has no additional charge for Azure VMs; the existing compute, disks, networking and monitored data can still cost money. There are no new VM, network or alert resources in this lab.

The assignments cover the entire workload resource group, not just the two IDs used in the queries. This rehearsal requires **exactly the two approved Azure VMs** in `RG`. Define and run this read-only check before changing anything. The CLI examples repeat it and pin the subscription and resource group; stop if it fails.

```bash
ep09_check_scope() {
  if [[ -z "${AZURE_CONFIG_DIR:-}" || -z "${RG:-}" || -z "${WIN_VM:-}" || -z "${LINUX_VM:-}" ||
        -z "${WIN_ID:-}" || -z "${LINUX_ID:-}" ]]; then
    printf 'Stop: select the approved workload and dedicated CLI profile first.\n' >&2
    return 1
  fi

  EP09_SUBSCRIPTION=$(AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az account show --query id --output tsv) || return 1
  [[ -n "$EP09_SUBSCRIPTION" ]] || return 1
  RG_ID="/subscriptions/$EP09_SUBSCRIPTION/resourceGroups/$RG"

  (
    shopt -s nocasematch
    vm_path="$RG_ID/providers/Microsoft.Compute/virtualMachines"
    if [[ "$WIN_ID" != "$vm_path/$WIN_VM" || "$LINUX_ID" != "$vm_path/$LINUX_VM" ]]; then
      printf 'Stop: handoff VM IDs do not match this subscription, group and VM names.\n' >&2
      exit 1
    fi

    inventory=$(AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az vm list --subscription "$EP09_SUBSCRIPTION" \
      --resource-group "$RG" --query '[].[id, storageProfile.osDisk.osType]' --output tsv) || exit 1
    windows="$WIN_ID"$'\t'Windows
    linux="$LINUX_ID"$'\t'Linux
    if [[ "$inventory" != "$windows"$'\n'"$linux" && "$inventory" != "$linux"$'\n'"$windows" ]]; then
      printf 'Stop: the group must contain exactly the approved Windows and Linux VMs.\n' >&2
      exit 1
    fi
  )
}

ep09_check_scope
```

In Azure Resource Graph Explorer, select only the approved workload subscription. In a local copy of each query, replace every `REPLACE_WITH_WINDOWS_VM_RESOURCE_ID` and `REPLACE_WITH_LINUX_VM_RESOURCE_ID` with the full `WIN_ID` and `LINUX_ID`, respectively. The query copies contain private identifiers; don't commit them.

## 1. Verify assessment and check who already owns scheduling

1. In **Policy > Assignments**, include inherited assignments and confirm `Enable-AUM-CheckUpdates` applies to the workload subscription. In **Azure Update Manager > Machines**, confirm periodic assessment is enabled for both VMs. Under **History > By machines**, look for a recent successful assessment. The [assessment query](queries/assessment.kql) shows the latest assessment timestamp and status in Azure Resource Graph. Confirm `Succeeded`; a recent timestamp, missing status, warning, or failed result does not prove healthy assessment. If the result is missing or unsuccessful, check Update Manager history and resolve it with the ALZ owner; do not add a duplicate assignment here.
2. In Update Manager and **Maintenance configurations**, review existing scheduled updates, including any dynamic scopes that could match either VM after a tag change. Also check inherited schedule policies and any external patching process. If the same VM or window already has an owner, stop and agree on one schedule owner rather than stacking schedules. [The coverage query](queries/coverage.kql) gives a starting inventory of direct links; it does not rule out dynamic scope or tools outside Azure.
3. Check both VMs' full resource IDs in the portal against `WIN_ID` and `LINUX_ID`. Note each VM's existing `PatchRing` tag and patch orchestration setting so you can restore them later. If the tag is already in use, stop and resolve that overlap. Keep both VMs untagged through the Stage 1 and Stage 2 deployment reviews; opt Windows in only in step 3.

## 2. Preview the rings and access separately

### Stage 1 — maintenance schedules and non-enforcing policies

| Lab ring | Opt-in tag | Recurrence | Window (Central time) |
|---|---|---|---|
| dev | `PatchRing=ep09-dev` | `Month Second Tuesday Offset1` | Day after Patch Tuesday, 3 hours |
| prod | `PatchRing=ep09-prod` | `Month Third Tuesday Offset1` | Seven days after dev, 3 hours 55 minutes |

The resource group, Azure VM resource type and exact ring tag all limit membership. Both rings support the lab's Windows and Linux Azure VMs. Leave prod empty in the initial demo; test it separately on the disposable Linux VM only if needed, with a fresh membership review.

Set the schedule start date and local time in Central time (`yyyy-MM-dd HH:mm`). Pick a date safely in the future with time to review and remediate; Microsoft requires at least 15 minutes' notice when creating the schedule. Keep the same value for both previews and deployments. Confirm the **next run** displayed by Azure matches the intended recurrence before depending on it.

**Upgrading from the older Episode 9 draft?** Grants are now named from the resource group ID, role definition ID, and policy identity principal ID. Recreating a deleted policy assignment gives it a new principal and thus a new grant name; an orphaned grant no longer blocks it. The deployment does not remove orphaned grants.

If an older grant is still attached to a **current** policy identity at this exact scope, Azure may reject the new grant with `RoleAssignmentExists`. Before Stage 2, record the two policy principal IDs and use the previous deployment records to identify any legacy Contributor grants by their full role-assignment resource IDs. With approval and no remediation running, remove only those confirmed legacy Episode 9 grants at the lab resource group, then preview and apply Stage 2 and verify Contributor on both current identities before remediating. Keep the policy assignments and schedules in place; leave unrelated and inherited grants untouched. If you can't confirm a grant's ownership or approve the brief permissions gap, stop and ask the scope owner.

For each deployment, run `az deployment group validate` first (replace `what-if` with `validate` in the command below). Then review what-if:

```bash
export EP09_START='<future Central date and time>'
ep09_check_scope && AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az deployment group what-if --name ep09-schedules \
  --subscription "$EP09_SUBSCRIPTION" --resource-group "$RG" --parameters lab/main.bicepparam
```

Expect only `mc-ep09-dev` and `mc-ep09-prod` and the two `DoNotEnforce` policy assignments with system-assigned identities. Neither stage should propose changes outside the workload RG. Stop if the preview is inconclusive or proposes an unrelated change. Stage 1 does not grant permission, attach schedules to VMs, or install patches. After approval for Stage 1 only, run the command with `create` in place of `what-if`, still using `DoNotEnforce` and with both VMs untagged.

### Stage 2 — preview the policy identities' scoped grants

A combined what-if can fail because the new policy principal IDs don't exist until Stage 1 is applied. After applying Stage 1, confirm both assignments are at `$RG`, remain `DoNotEnforce`, and point to their matching Episode 9 schedules. Run the whole block **off camera** for a preview. It reads the real system-assigned principal IDs from those exact assignments and stops if either ID is missing, invalid, or duplicated.

```bash
ep09_access() (
  set -euo pipefail
  shopt -s nocasematch
  ep09_check_scope || exit 1
  export AZURE_CONFIG_DIR
  assignment_path="https://management.azure.com$RG_ID/providers/Microsoft.Authorization/policyAssignments"
  principal_query="[@] | [?identity.type == 'SystemAssigned' && properties.enforcementMode == 'DoNotEnforce'].identity.principalId | [0]"
  DEV_PRINCIPAL=$(az rest --method get --subscription "$EP09_SUBSCRIPTION" \
    --url "$assignment_path/ep09-patch-dev?api-version=2024-04-01" --query "$principal_query" -o tsv) || exit 1
  PROD_PRINCIPAL=$(az rest --method get --subscription "$EP09_SUBSCRIPTION" \
    --url "$assignment_path/ep09-patch-prod?api-version=2024-04-01" --query "$principal_query" -o tsv) || exit 1
  guid_pattern='^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
  zero='00000000-0000-0000-0000-000000000000'
  if [[ ! "$DEV_PRINCIPAL" =~ $guid_pattern || ! "$PROD_PRINCIPAL" =~ $guid_pattern ||
        "$DEV_PRINCIPAL" == "$PROD_PRINCIPAL" || "$DEV_PRINCIPAL" == "$zero" || "$PROD_PRINCIPAL" == "$zero" ]]; then
    printf '%s\n' 'Stop: expected two distinct system-assigned Episode 9 policy principal IDs.' >&2
    exit 1
  fi
  access_role=Contributor # Fixed by lab/access.bicep; not a deployment input.
  access_action=what-if
  if [ "${1:-}" = --apply ]; then
    if [[ "$RG_ID" != "${EP09_APPROVED_RG_ID:-}" ||
          "$DEV_PRINCIPAL" != "${EP09_APPROVED_DEV_PRINCIPAL:-}" ||
          "$PROD_PRINCIPAL" != "${EP09_APPROVED_PROD_PRINCIPAL:-}" ]]; then
      printf '%s\n' 'Stop: the approved access tuple is missing or differs from the current scope or identities. Run a new preview and get fresh approval.' >&2
      exit 1
    fi
    access_action=create
  fi
  az deployment group validate --name ep09-access --subscription "$EP09_SUBSCRIPTION" \
    --resource-group "$RG" --template-file lab/access.bicep \
    --parameters devPrincipalId="$DEV_PRINCIPAL" prodPrincipalId="$PROD_PRINCIPAL" || exit 1
  az deployment group "$access_action" --name ep09-access --subscription "$EP09_SUBSCRIPTION" \
    --resource-group "$RG" --template-file lab/access.bicep \
    --parameters devPrincipalId="$DEV_PRINCIPAL" prodPrincipalId="$PROD_PRINCIPAL" || exit 1
  printf 'Stage 2 access tuple (keep private):\n  Resource group ID: %s\n  Dev principal ID: %s\n  Prod principal ID: %s\n  Role: %s\n' \
    "$RG_ID" "$DEV_PRINCIPAL" "$PROD_PRINCIPAL" "$access_role"
)

ep09_access
```

Expect exactly one Contributor grant for each listed policy identity at the printed resource group ID, not at the subscription. Compare the what-if grants with the printed tuple. Stop if the preview is inconclusive or any grant differs. Record the exact resource group ID, the dev and prod principal IDs, and the fixed Contributor role in a private approval record. Keep the IDs out of the recording and repository.

Only after separate approval of that preview, run this off camera in the same Bash session. Fill the placeholders from the private approval record, **not** from fresh CLI lookups. `--apply` rechecks the scope and identities against those inputs and stops if any value is missing or differs (ignoring case).

```bash
EP09_APPROVED_RG_ID='<approved full resource group ID>' \
EP09_APPROVED_DEV_PRINCIPAL='<approved dev policy principal ID>' \
EP09_APPROVED_PROD_PRINCIPAL='<approved prod policy principal ID>' \
ep09_access --apply
```

If the scope or either identity changed, preview again and get fresh approval before applying. Verify both grants directly before any enforcement or remediation. Do not broaden permissions to work around a failed deployment.

In **Policy > Compliance**, review `ep09-patch-dev` and `ep09-patch-prod` at the lab resource group. Allow time for evaluation, or request a scan at the same scope:

```bash
ep09_check_scope && AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az policy state trigger-scan \
  --subscription "$EP09_SUBSCRIPTION" --resource-group "$RG"
```

With both VMs untagged, neither should be an applicable target for either ring. Treat any unexpected target as a stop condition. What-if previews the deployment; policy compliance is the separate membership check after opt-in.

**Do not start a remediation task during this preview.** `DoNotEnforce` stops policy from applying its effect on its own, but still allows manual remediation.

## 3. Enable and attach the dev VM

Only after both grants are verified, confirm a fresh successful Windows assessment and agree on a patch and possible reboot window. With approval to opt Windows in, set `PatchRing=ep09-dev` on `WIN_VM` only. Leave `LINUX_VM` untagged as the control and prod empty. While the assignments are still in `DoNotEnforce`, verify Windows is **NonCompliant** for dev (eligible but not linked), Linux is outside both rings, and prod has no eligible VM. Stop on any other membership.

Preview Stage 1 with `Default` using the same `EP09_START`; Stage 2 does not need redeployment if the policy identities did not change:

```bash
ep09_check_scope && AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az deployment group what-if --name ep09-schedules \
  --subscription "$EP09_SUBSCRIPTION" --resource-group "$RG" \
  --parameters lab/main.bicepparam --parameters policyEnforcementMode=Default
```

After review and approval, confirm the exact `WIN_ID` is still the only VM with `PatchRing=ep09-dev`, the `LINUX_ID` remains untagged, and prod is empty. Run it with `create` in place of `what-if`. Recheck membership and the exact assignment scope immediately before creating an explicit remediation task on **only** the dev assignment. Stop on any drift or overlap. The full assignment ID keeps the task on the lab policy:

```bash
ep09_check_scope && AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az policy remediation create --name ep09-dev-onboard \
  --subscription "$EP09_SUBSCRIPTION" --resource-group "$RG" \
  --policy-assignment "$RG_ID/providers/Microsoft.Authorization/policyAssignments/ep09-patch-dev" \
  --resource-discovery-mode ReEvaluateCompliance
```

Finish changes at least 15 minutes before the actual maintenance window. Wait for remediation to finish. In **Azure Update Manager > Machines**, confirm `WIN_VM` has the `mc-ep09-dev` link in `RG` and **Customer Managed Schedules**. The [coverage query](queries/coverage.kql) compares the direct schedule links with assessment and patch modes. Verify that both VMs still have periodic assessment and that `LINUX_VM` has no Episode 9 maintenance assignment. If assessment changes, stop and check the inherited ALZ assignment with its owner. A ring tag or a policy compliance result is not proof that the window can run.

Changing or removing a ring tag is not cleanup for a schedule link already deployed. Detach the old link before opting a VM into a different ring.

## 4. Prove a scheduled run

Keep the opted-in VM up from at least 15 minutes before the window until the run completes. Plan the lab and recording around the next dev window; this lab does not create a temporary daily schedule.

In **Azure Update Manager > History > By maintenance run ID**, open the completed `mc-ep09-dev` run and check its run ID, time, and participating machine. Open the per-VM operation result for status, installed or failed update counts, and reboot outcome. Use the [run query](queries/runs.kql) in Azure Resource Graph Explorer to tie the maintenance run ID to its VM installation result. The portal is the primary check if the query has not populated or cannot correlate the rows.

Keep the evidence separate: **assessment** says what is missing; **coverage** says which schedule is linked; **run history** shows whether that schedule actually ran and what it installed. A completed run can install zero updates. Do not present a missing run or an assessment as successful patching. Routing comes in Episode 10 and alert coverage in Episode 11; neither is deployed here. [Microsoft sources and the recording checklist](script.md#check-before-recording) cover what still needs proof.

## Offline checks

With PowerShell 7, Pester 5, Bash, Bicep (on `PATH` or at `~/.azure/bin/bicep`) and the public AVM modules already cached, run this from the episode folder:

```bash
pwsh -NoProfile -Command 'Invoke-Pester -Path tests -Output Detailed'
```

The tests compile the unchanged template and parameters, check deployment and query boundaries, and exercise the Bash examples against a mock Azure CLI. They do not connect to Azure.

## Clean up

For the core series, retain the approved schedule and its evidence for episode 12 so the learner can see an already-owned configuration onboard a new opted-in VM. Keep future installation windows and reboots in mind. If continuing later is not approved, clean up now and use the captured evidence in episode 12 instead. Do not create a duplicate schedule. Before cleanup, reconfirm the original test subscription, `RG` and full resource IDs in the portal; don't widen the scope if other machines have since been added.

1. After the run ends, stop any Episode 9 remediation still in progress. Prevent reattachment before removing links: if the assignments are still enforced, switch both Episode 9 assignments to `DoNotEnforce` (preview the change first). Restore the recorded `PatchRing` values on any tagged VMs, or remove just the lab tag if none was present before.
2. Remove the VM links from **Machines** on the Episode 9 maintenance configurations. Check for both `mc-ep09-dev` and `mc-ep09-prod`. Restore the original patch orchestration on any remediated VM, leaving the periodic assessment setting unchanged. These steps cannot undo installed updates.
3. In **Policy > Assignments**, record the principal IDs of `ep09-patch-dev` and `ep09-patch-prod`. In the lab resource group's **Access control (IAM)**, remove only their Episode 9 Contributor grants. Delete those two policy assignments and the two Episode 9 maintenance configurations. If a deployment was partial, inspect what actually exists rather than deleting by prefix.
4. Confirm that no Episode 9 schedule links, policy assignments or identity grants remain and that ALZ's assessment still applies. Do not delete the existing workload resource group, VMs, DCRs or any ALZ/AMBA-owned resources. Follow the [handoff retirement steps](../../docs/platform-handoff.md#continue-or-retire-the-workload) for eventual workload cleanup.
