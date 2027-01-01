# Episode 10: add or verify baseline alerts with AMBA

[Script](script.md) · [Video description](description.md) · [Platform handoff](../../docs/platform-handoff.md)

Azure Landing Zones (ALZ) owns the logging foundation and its monitoring assignments. This lab inventories what already alerts you, then applies the upstream Azure Monitor Baseline Alerts (AMBA) ALZ pattern for one selected missing coverage — the VM heartbeat alert — or reuses the deployed pattern if AMBA is already present. It does not deploy a second workspace, a second alerting template, or a parallel action group. See the [platform handoff](../../docs/platform-handoff.md) for the ownership contract.

**Status:** offline checks only. No step in this guide has been executed against Azure for this series, and AMBA's own alert rules are not yet proven. Treat every expected output below as what to capture and confirm when you run it, not as a recorded result. This repository adds no second alerting template; the lab deploys the pinned upstream template plus a placeholder parameter file.

## Before you start

- [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload) from episodes 6 and 7. This lab proves the heartbeat rule against `WIN_VM` in that same approved test workload resource group. Use the approved test landing-zone subscription and the dedicated test CLI profile. Never use production, and never substitute another subscription.
- The ALZ management-group hierarchy from episodes 2 to 5 must exist. Record in your private handoff: the landing-zone root management group ID (`AMBA_ROOT_MG_ID`), the five management-group names from the bootstrap, the subscription that will host the monitoring identity, and the test region.
- Use a current Azure CLI. Run the examples in one Bash session from this episode directory. Confirm the account before any change, and keep the real IDs out of commits and recordings:

```bash
export AZURE_CONFIG_DIR='<absolute path to the test Azure CLI profile>'
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az account show --query '{subscription:name,state:state, subscriptionId:id,tenantId:tenantId}' -o table
```

- Stop unless the tenant and subscription match your private handoff and the subscription is enabled.

Set the handoff values once per shell session:

```bash
AMBA_ROOT_MG_ID='<landing-zone root management group ID from the private handoff>'
AMBA_PREFIX='<company prefix used by the episode 3 bootstrap>'
AMBA_IDENTITY_MG='<identity management group name>'
AMBA_MANAGEMENT_MG='<management management group name>'
AMBA_CONNECTIVITY_MG='<connectivity management group name>'
AMBA_LANDINGZONE_MG='<landing zones management group name>'
AMBA_MGMT_SUBSCRIPTION_ID='<subscription id that will host the monitoring identity>'
AMBA_REGION='<region for the monitoring resource group and the deployment>'
```

Define and run this read-only guard before anything else. It pins the management-group scope and refuses to run with handoff values missing:

```bash
ep10_check_scope() {
  if [[ -z "${AZURE_CONFIG_DIR:-}" || -z "${AMBA_ROOT_MG_ID:-}" || -z "${AMBA_MGMT_SUBSCRIPTION_ID:-}" || -z "${AMBA_REGION:-}" ]]; then
    printf 'Stop: set the handoff variables first (see Before you start).\n' >&2
    return 1
  fi
  if [[ "$AMBA_ROOT_MG_ID" != /providers/Microsoft.Management/managementGroups/* ]]; then
    printf 'Stop: AMBA_ROOT_MG_ID must be a management group resource ID.\n' >&2
    return 1
  fi
  EP10_SUBSCRIPTION=$(AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az account show --query id --output tsv) || return 1
  [[ -n "$EP10_SUBSCRIPTION" ]] || return 1
}

ep10_check_scope
```

Requirements before deploying:

- Register `Microsoft.AlertsManagement` and `Microsoft.Insights` on every subscription in scope.[2]
- The deploying principal needs a least-privilege set — Managed Identity Contributor, Monitoring Policy Contributor and User Access Administrator (with the condition that excludes admin roles) — instead of Owner.[2] The heartbeat policy's remediation itself requires **Monitoring Policy Contributor** and **Managed Identity Operator** at scope.[4][9]
- For heartbeat-based log alerts, VM Insights performance collection must be enabled — the ALZ platform's agent deployment (episode 4) and the telemetry proof from episodes 6 to 8 cover this.[2][10]

**What costs money.** This lab creates no new compute, storage or networking. Policy assignments, alert rules, action groups and the `rg-amba-monitoring-001` monitoring resource group carry no compute charge. The recurring cost is the alert rules themselves: Azure Monitor charges alert rules by the type and number of signals monitored and the evaluation frequency; log alert rules are billed by query execution interval.[7][8] The heartbeat rule is a log alert evaluated every 5 minutes, so it adds a small recurring charge per subscription.[4][8] Activity, service and resource health alert rules are free.[8] Action group notifications are charged separately by notification type.[7] That is why the lab parameter file enables only the VM initiative plus notification assets: every other initiative toggle defaults to `Yes` upstream,[3] and each enabled initiative family can add its own billable rules. Confirm current rates on the [pricing page](https://azure.microsoft.com/en-us/pricing/details/monitor/) before recording.

Three upstream defaults bite in a lab:

- `ALZMonitorResourceGroupLocation` defaults to `northeurope`. The commands below override it with your test region.[3]
- Resources tagged `MonitorDisable` with any value in `true`, `Test`, `Dev`, `Sandbox` are excluded from monitoring — including the heartbeat rule.[3][4] Check `WIN_VM`'s tags in step 1 before deploying.
- `includeAlzAlertsOnly` defaults to `Yes`: AMBA's alert processing rule routes only alerts generated by AMBA-deployed policies, so existing alerts do not reroute.[3]

## 1. Inventory existing coverage

In the portal: **Azure Monitor > Alerts > Alert rules**, **Action groups**, **Alert processing rules**, and **Policy > Assignments** with inherited assignments included. Check ALZ's own Service Health configuration — `Deploy-SvcHealth-BuiltIn` if present — before enabling overlapping AMBA coverage.[10]

In Bash, from this episode directory:

```bash
ep10_check_scope
# Existing log (scheduled-query) alert rules, including any heartbeat rule.
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az monitor scheduled-query list \
  --subscription "$EP10_SUBSCRIPTION" \
  --query '[].{name:name, enabled:properties.enabled, scopes:properties.scopes}' -o table
# Metric and activity alert rules.
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az monitor alert-rule list \
  --subscription "$EP10_SUBSCRIPTION" \
  --query '[].{name:name, enabled:properties.enabled}' -o table
# Action groups and alert processing rules.
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az monitor action-group list \
  --subscription "$EP10_SUBSCRIPTION" \
  --query '[].{name:name}' -o table
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az monitor alert-processing-rule list \
  --subscription "$EP10_SUBSCRIPTION" \
  --query '[].{name:name}' -o table
# Assignments at the landing-zone root management group (the AMBA pattern deploys here).
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az policy assignment list \
  --management-group "$AMBA_ROOT_MG_ID" \
  --query '[].{name:name, scope:scope}' -o table
# Anything AMBA has already deployed in this subscription, by tag.
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az resource list \
  --subscription "$EP10_SUBSCRIPTION" --tag _deployed_by_amba \
  --query '[].{name:name, type:type}' -o table
```

Expected output: a list per resource type. The last query is empty unless an AMBA deployment already exists — AMBA-tagged resources and an `amba-MainDeployment` deployment are the tells.[5] Also check `WIN_VM`'s tags for `MonitorDisable` (see the defaults above) and record its current tags so you can restore them.

Save one row per selected signal in your private handoff: resource/target scope, condition, owning policy or initiative, rule ID, action group, and intended receiver — plus the overlap decisions.[10] Then pick a branch:

- **Already covered by AMBA:** verify the existing assignment and reuse its rule and routing. Skip to step 4; do not deploy again.
- **Already covered by ALZ or another approved owner:** leave it there and select a genuinely different, missing rule. Do not create an overlapping rule to make the video work.
- **Rule missing at a scope AMBA already owns:** change only the owning release configuration or existing assignment. Do not rerun a second deployment on that scope.
- **No AMBA owner and coverage is missing:** continue to step 2.

## 2. Preview the official path

Pin the release. `2026-10-16` is the current upstream tag (verified January 1, 2027); bump it deliberately and re-review the parameter surface, never silently.[3][11]

The lab parameter file `lab/alz-ep10.param.json` enables the VM initiative plus notification assets and the Service Health initiative, and leaves the other initiative toggles off. If step 1 shows ALZ already owns Service Health alerting, set `enableAMBAServiceHealth` to `No` in a local copy and re-preview — and if the preview or deployment then fails to create the action group or processing rule, that combination is not supported by this release: stop, record it, and revise the rollout scope rather than working around it.[10]

The commands override the parameter file's placeholders with the handoff values. Validate first:

```bash
ep10_check_scope
AMBA_TEMPLATE_URI="https://raw.githubusercontent.com/Azure/azure-monitor-baseline-alerts/2026-10-16/patterns/alz/alzArm.json"
AMBA_DEPLOY_PARAMS=(
  --parameters lab/alz-ep10.param.json
  --parameters enterpriseScaleCompanyPrefix="$AMBA_PREFIX"
  --parameters platformManagementGroup="$AMBA_PREFIX-platform"
  --parameters IdentityManagementGroup="$AMBA_IDENTITY_MG"
  --parameters managementManagementGroup="$AMBA_MANAGEMENT_MG"
  --parameters connectivityManagementGroup="$AMBA_CONNECTIVITY_MG"
  --parameters LandingZoneManagementGroup="$AMBA_LANDINGZONE_MG"
  --parameters managementSubscriptionId="$AMBA_MGMT_SUBSCRIPTION_ID"
  --parameters ALZMonitorResourceGroupLocation="$AMBA_REGION"
)
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az deployment mg validate \
  --name ep10-amba-validate \
  --management-group-id "$AMBA_ROOT_MG_ID" --location "$AMBA_REGION" \
  --template-uri "$AMBA_TEMPLATE_URI" "${AMBA_DEPLOY_PARAMS[@]}"
```

Expected output: validation succeeds with no errors. `REPLACE_WITH_MANAGEMENT_SUBSCRIPTION_ID` or `REPLACE_WITH_TEST_REGION` left in place will surface as a validation failure — that is the intended gate.

Then review the what-if (replace `validate` with `what-if` and the deployment name with `ep10-amba-preview`):

```bash
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az deployment mg what-if \
  --name ep10-amba-preview \
  --management-group-id "$AMBA_ROOT_MG_ID" --location "$AMBA_REGION" \
  --template-uri "$AMBA_TEMPLATE_URI" "${AMBA_DEPLOY_PARAMS[@]}"
```

Expect policy set and policy definitions, initiative assignments mapped per the upstream table — Identity, Management and Connectivity initiatives to their management groups, the VM initiative to the landing-zone group, Service Health and notification assets to the root[2] — and the monitoring resource group and user-assigned identity (`id-amba-prod-001` by default) in the management subscription.[3] Nested subscription-scoped deployments may not appear fully in a management-group what-if; confirm the scope and count against the mapping table and the inventory from step 1 before approving. Keep real IDs out of preview footage.

After review and approval — and only the approved change — continue.

## 3. Deploy the selected coverage

Run the same command with `create` in place of `what-if` and the name `ep10-amba`:

```bash
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az deployment mg create \
  --name ep10-amba \
  --management-group-id "$AMBA_ROOT_MG_ID" --location "$AMBA_REGION" \
  --template-uri "$AMBA_TEMPLATE_URI" "${AMBA_DEPLOY_PARAMS[@]}"
```

Policies deploy existing-resource coverage with `deployIfNotExists` by default, so the heartbeat rule is deployed against the VMs that already exist.[6] In **Policy > Compliance**, check the new assignments at the root and landing-zone management groups; allow time for evaluation, or request a scan at the same scope. Confirm the monitoring resource group and identity exist in the handoff subscription. Record the release, initiative/assignment IDs and scopes in the private handoff for episodes 11 to 13.[10]

## 4. Prove the rule, the signal and the delivery separately

1. **The rule.** Locate it in the monitoring resource group:

```bash
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az monitor scheduled-query list \
  --subscription "$EP10_SUBSCRIPTION" \
  --query "[?contains(displayName, 'HeartBeat')].{name:displayName, enabled:properties.enabled, scopes:properties.scopes}" -o table
```

Expect `<subscription name>-VMHeartBeatAlert`, enabled, scoped to the test subscription.[4] Confirm the rule's window (6 hours), evaluation frequency (5 minutes) and threshold (10 minutes, unless overridden) match the deployed parameters.

2. **The channel.** Test the action group in the portal. This proves the notification path, not the alert rule — label the footage "delivery test only."

3. **A real firing.** Inside an approved test window, stop `WIN_VM`:

```bash
AZURE_CONFIG_DIR="$AZURE_CONFIG_DIR" az vm stop \
  --resource-group "$RG" --name "$WIN_VM"
```

Allow at least the 10-minute threshold plus one evaluation period. In **Azure Monitor > Alerts**, confirm the heartbeat rule fires for the VM and the action group notification arrives. Start the VM, confirm a fresh heartbeat in the workspace, and confirm the alert auto-resolves (10 minutes by default, auto-mitigate on).[4] Do not interrupt shared monitoring or a real workload; if no live condition was produced, say so and use the labeled action-group test instead.[10]

Save the selected rule, owner and delivery evidence in the private handoff for [episode 11](../11-amba-tuning/README.md). No teardown of shared alerts between episodes.

## Troubleshooting

- **No heartbeat rule after the deployment.** Check `WIN_VM`'s tags first — `MonitorDisable` with `true`, `Test`, `Dev` or `Sandbox` excludes it.[3][4] Then confirm the VM initiative assignment exists at the landing-zone management group, check compliance for the assignment, and request a scan at that scope if evaluation is slow. The rule is a subscription-scoped scheduled query in `rg-amba-monitoring-001`, not a per-VM resource.[4]
- **The rule exists but never fires.** Confirm the VM is sending heartbeats: agent extension, DCR association and fresh data in the workspace (episodes 6 to 8's method). Then check the rule's enabled state, window, evaluation frequency and whether a per-VM `_amba-Heartbeat-threshold-Override_` tag changed the threshold.[4]
- **The alert fires but nobody is notified.** Check the action group's receivers, then the processing rule's severity filters. Remember `includeAlzAlertsOnly=Yes` routes only AMBA-deployed alerts — a non-AMBA alert will not flow through it.[3] Test the action group separately to isolate the channel.
- **The deployment fails on permissions.** The deployer needs the least-privilege set from Before you start; the heartbeat remediation needs Monitoring Policy Contributor and Managed Identity Operator at scope.[2][4][9] Providers `Microsoft.AlertsManagement` and `Microsoft.Insights` must be registered on every subscription in scope.[2]
- **The what-if shows unrelated changes.** Stop. Review against the step 1 inventory and the initiative mapping; do not approve a preview that touches signals or scopes outside the approved gap.[10]

## Clean up

For the core series, **retain** the AMBA deployment and the heartbeat rule through episodes 11 and 12 — episode 11 tunes the owning configuration and episode 12 onboards a new workload onto the same platform. Keep future alert evaluation charges in mind.[10] If continuing is not approved, clean up now and use the captured evidence instead.

1. Restore anything the test changed: start `WIN_VM`, confirm a fresh heartbeat, and restore any tags you modified in step 1.
2. For a full removal, use the upstream maintenance script, which targets resources marked `_deployed_by_amba`; run it in what-if mode first and review the list — it deletes alerts, policy assignments and definitions, role assignments, the monitoring identity, action groups and processing rules, and removes resource groups only if empty.[5] Do not run it against the shared platform without the scope owner's approval.
3. For a targeted removal, delete only this episode's selected assignments and rules by their recorded IDs from the private handoff. Inspect what actually exists rather than deleting by prefix.
4. Confirm no episode 10 alerting remains where cleanup was approved, and that the episode 6 VMs, episode 7 associations and episode 9 schedule evidence are untouched. Follow the [handoff retirement steps](../../docs/platform-handoff.md#continue-or-retire-the-workload) for eventual workload cleanup.

## Offline notes

This lab contains no Bicep: the template is upstream and pinned by tag, and this repository adds no second alerting template. The only lab asset is `lab/alz-ep10.param.json`, a placeholder parameter file — real IDs, subscription IDs and management-group names stay in the private handoff and are passed as command-line overrides. The series continuity tests (`tests/test_series_continuity.py` at the repository root) check the link and ownership rules this guide follows.

## Sources

Checked January 1, 2027 — the same sources and dates as [the script](script.md#sources).