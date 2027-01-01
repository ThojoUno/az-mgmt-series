# Episode 6: What ALZ monitors, and what it misses

[Script](script.md) · [Cue sheet](cue-sheet.md) · [Queries](queries/demo.kql) · [Platform handoff](../../docs/platform-handoff.md)

## Start with the landing zone

Complete Episodes 4 and 5 first. Use the test subscription under **Landing Zones > Online** and the shared Log Analytics workspace from the handoff. Confirm `Deploy-VM-Monitoring` is inherited. ALZ owns the workspace, the agent identity, AMA deployment and the standard DCRs and associations; don't deploy or edit any of them here.

Use **`rg-ep06-ama-dcr`**, **`vm-ep06-win`** and **`vm-ep06-linux`** if already present. Start them if needed. Before continuing, confirm the platform's extensions and DCR associations on both VMs and recent heartbeats in the shared workspace (query 1). If the baseline is missing, resolve it through the inherited assignment with the platform owner; don't install another agent or assign another baseline.

Only if the RG and both VMs are absent, use the optional workload-only [template](lab/main.bicep) below. If the RG or one VM already exists, use the approved workload provisioning path to add only what's missing and keep the exact names. Wait for ALZ policy to onboard the VMs before proceeding.

```bash
export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
az deployment sub what-if --name ep06-vms --location eastus --parameters lab/main.bicepparam
```

Review the preview. If it contains only the expected lab workload, run `create` in place of `what-if`. Run examples from this folder in the approved test CLI context; verify the active tenant and subscription first. Replace `eastus` as needed.

**Costs:** the retained workload can incur charges for VMs, disks, a NAT gateway, a public IP and log ingestion. Deallocation saves VM compute, but not all costs. Plan the lab schedule before starting.

**Status:** the prior manual events/syslog filter was demonstrated on Linux and Windows under ALZ on December 30, 2026. The revised one-association lab and the Episode 7 handoff have only been checked offline; verify the expected steps in your test landing zone.

## 1. Check coverage before adding a rule

For **both VMs**, list [all current DCR associations](https://learn.microsoft.com/en-us/cli/azure/monitor/data-collection/rule/association) under **Monitor → Data Collection Rules**, or use `az monitor data-collection rule association list-by-resource --resource <VM resource ID>`. Open each associated DCR and inspect its sources, streams and filters (including XPath and transforms), and every destination. Compare with [the proposed rule](lab/events-rule.bicep) for Windows Application/System and Linux `user` syslog. Ask the platform owner about other collectors and effective inherited policies that might deploy or already collect those logs. Include other workspaces in the inventory; a separate destination doesn't by itself justify collecting the same event twice.

- **Already covered by another rule or collector:** reuse that collection. Skip rule creation and association, and use the existing data or a labeled recorded example for the walkthrough. Do not bypass or edit an ALZ-owned rule. If the coverage is partial, stop and agree on a nonoverlapping configuration with the owner before using a template that collects both streams.
- **The exact Episode 6 rule already exists:** verify its source filters and destination; don't redeploy it. If Linux is already correctly linked, skip steps 2 and 3's association write. Set a fresh `RUN_TAG` using the line in step 2 and run just the post-link samples to verify the filter. If Episode 7 policy is already present, use its verification path rather than undoing it to reset the shot.
- **Missing and no overlap:** record the gap for each VM. An empty query by itself cannot prove no other collector exists. If sources or ownership are unresolved, stop before any rule deployment or association.

## 2. Prove the gap, then create only the extra rule

For the no-overlap branch, in one Bash session get the Linux VM ID, make a marker, and write one `user.err` message **before** creating or linking a new DCR:

```bash
LINUX_VM_ID=$(az vm show -g rg-ep06-ama-dcr -n vm-ep06-linux --query id -o tsv)
RUN_TAG="EP06-$(date -u +%Y%m%dT%H%M%SZ)"
printf '%s\n' "$RUN_TAG"
az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript \
  --query 'value[0].message' -o tsv \
  --scripts "logger -p user.err '$RUN_TAG before association'; journalctl --since '5 minutes ago' --no-pager | grep -F '$RUN_TAG'"
```

In shared workspace **Logs**, confirm fresh baseline data (query 1). Paste the exact `RUN_TAG` into query 2 and allow for ingestion lag. If the table doesn't exist yet, say so rather than calling it an empty result. **If the marker arrives, stop: reuse the existing collector instead of creating or linking another rule.**

Only after these checks, and only if `dcr-ep06-events` does not exist, copy [the sample parameters](lab/events-rule.bicepparam) to a git-ignored local file. **Returning from an older draft?** Remove `param vmResourceGroupName`, `param vmNames`, and `param associateRule` from `lab/events-rule.local.bicepparam`. Keep the existing workspace ID and region, or start from the new sample and copy those two values back. The old fields cause `BCP259`; association is now a separate step. Set `workspaceResourceId` to the exact shared workspace ID and `location` to the workspace region ([DCR region guidance](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-create-edit)). This workload DCR belongs in `rg-ep06-events-rule`, separate from platform resources.

```bash
test -e lab/events-rule.local.bicepparam || cp lab/events-rule.bicepparam lab/events-rule.local.bicepparam
# Set the workspace ID and region in the local file before continuing.
az deployment sub what-if --name ep06-rule --location eastus --parameters lab/events-rule.local.bicepparam
```

The preview should show only the lab rule and its resource group if absent. If approved, run `create` in place of `what-if`. Set the rule ID for the association step only once you have verified the existing or newly created rule:

```bash
DCR_ID=$(az resource show -g rg-ep06-events-rule -n dcr-ep06-events \
  --resource-type Microsoft.Insights/dataCollectionRules --query id -o tsv)
```

In **Monitor → Data Collection Rules → dcr-ep06-events → Resources**, check which VMs are already associated. Continue with the write below only if the Linux association is both missing and nonoverlapping.

## 3. Link Linux only, then prove the filter

Use the first-party [association CLI](https://learn.microsoft.com/en-us/cli/azure/monitor/data-collection/rule/association) to create exactly one association. It points at the existing DCR and does not install the agent. Leave Windows unlinked for the next episode.

```bash
az monitor data-collection rule association create --name dcra-ep06-events \
  --resource "${LINUX_VM_ID:?missing Linux VM ID}" --rule-id "${DCR_ID:?missing Ep6 DCR ID}"
az monitor data-collection rule association list-by-resource --resource "$LINUX_VM_ID" \
  --query '[].{association:name,dcr:dataCollectionRuleId}' -o table
```

Expect exactly one result for `DCR_ID` on Linux alongside the ALZ links. Give AMA time to load the new configuration; on the optional Ubuntu image, `/etc/rsyslog.d/10-azuremonitoragent-omfwd.conf` is one sign that AMA configured rsyslog. It isn't proof that any particular payload made it to the workspace.

```bash
az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript \
  --query 'value[0].message' -o tsv \
  --scripts "logger -p user.err 'EP06 keep me $RUN_TAG'; logger -p user.err 'EP06 drop me $RUN_TAG'; logger -p user.info 'EP06 too quiet $RUN_TAG'; journalctl --since '5 minutes ago' --no-pager | grep -F '$RUN_TAG'"
```

Confirm all three new samples locally. In the shared workspace, rerun query 2 with the same marker once the keeper arrives; allow for ingestion lag before showing the expected absences.

| Message | Expected in the workspace | Why |
|---|---|---|
| `before association` | Absent | The new rule wasn't attached when the message was sent. |
| `EP06 keep me` | Present | `user.err` passes the level and the transform. |
| `EP06 drop me` | Absent | The `transformKql` filter drops it. |
| `EP06 too quiet` | Absent | The DCR collects Warning and above for `user`. |

The same DCR already has Windows Application/System event sources; Episode 7 proves Windows collection after policy attaches the rule. Don't create a second rule for that test.

## Carry forward and clean up

**Keep both VMs and their RG, `dcr-ep06-events` and its RG, and the manual Linux association.** Windows should still have its ALZ baseline only. Episode 7 uses this contrast, and Episodes 7–12 reuse the workload. Deallocate the VMs between sessions if appropriate; start them before running proofs. After Episode 12, follow the [platform handoff](../../docs/platform-handoff.md) for teardown order. Remove Episode 7 policy assignments and grants before retiring the Episode 6 workload and DCR; don't delete the shared workspace, inherited policies, ALZ identity or ALZ rules. Data in the shared workspace follows its retention settings.
