# Episode 5: Check inherited policy and add only a missing workload guardrail

**Start with:** [episode 4](../04-alz-platform/README.md), the lab subscription in **Landing Zones > Online**, and the decision sheet from [episode 2](../02-plan-your-landing-zone/lab/decision-sheet.md). Use the [platform handoff](../../docs/platform-handoff.md) to find the deployed resources. The repo rehearsed the platform and effective baseline on December 30, 2026 (Bicep accelerator **v2.6.0**, bootstrap **v7.3.4**, ALZ PowerShell **7.1.5**).[29][30][31] This exact guide and tag exercise were not rerun against Azure; the tag test below describes the expected outcome, not a result.

## 1. Compare with the accelerator policy plan

In **Management groups**, confirm the lab subscription is under Online. In **Policy > Assignments**, use the lab subscription as the scope.
Read each assignment's **source scope**, parameters, definition/initiative, enforcement mode, exclusions, and applicable exemptions or overrides. For an initiative, inspect its member definitions and configured effects; assignment presence alone isn't proof it applies to every resource.[13][14][15]
Use the [inherited policy query](lab/policy-evidence.md#inspect-the-effective-subscription-assignments) if a CLI list or UI filter hides ancestor assignments.[22]

| Check in the lab | Action |
|---|---|
| `Deploy-VM-Monitoring` | Keep the inherited assignment; verify referenced DCRs, identity and destination match the deployed baseline. Do not assign another copy or manually install a second agent for the baseline.[12][29] |
| `Enable-AUM-CheckUpdates` | Keep the inherited assessment assignment and verify the configured effect. Periodic assessment checks for missing updates; it neither installs them nor assigns a maintenance schedule. Episode 9 adds schedules without another assessment assignment.[17][29] |
| `Deny-Subnet-Without-Nsg` | If effective, plan an NSG on each lab subnet and verify the assignment's actual scope/effect. Don't turn it off to make a workload demo work.[29] |
| `Deploy-VM-Backup` | For the disposable lab, verify the omission approved before placement. If inherited from another scope, don't proceed with VM creation until the owner reviews it. Backup has protection/storage charges and a cleanup lifecycle; suppression here is not production guidance.[18][24][29] |
| `Enable-DDoS-VNET` | Verify it was omitted on the relevant scopes in this no-hub/no-plan lab. Revisit it if a real workload requires DDoS protection.[29] |
| `Deploy-MDFC-Config-H224`, Defender for Endpoint and `Deploy-SvcHealth-BuiltIn` | Inspect effective Defender plans, eligibility and actual notification settings if enabled; do not deploy placeholder emails or silently upgrade plans. The earlier endpoint onboarding failure was observed on Free; its cause wasn't proven. Record any effective Service Health assignment so episode 10 checks for AMBA overlap before adding alerts.[29] |

In **Policy > Compliance**, drill into the individual policy inside the initiative. **Not started** or an empty evaluation is not a pass. An assignment, a compliant evaluation, and actual telemetry prove different things. Existing noncompliant resources under `deployIfNotExists`/`modify` can require a separate remediation task; this episode does not remediate or add an alternative baseline.[12][28]

Record the full effective **assignment IDs** (not definition IDs), scopes, initiative member effects and evidence in the [platform handoff](../../docs/platform-handoff.md). If monitoring/assessment are absent or deliberately disabled, stop and fix them through the accelerator's owning configuration before proceeding to the monitoring labs.

## 2. Add a tag requirement only if it's missing

1. Pick one actually required tag from the decision sheet. Example: `Workload` on taggable resources inside **a disposable workload RG**, not on the lab subscription, landing-zone MG or shared logging RG. If the task is instead to require a tag on RG creation, this is the wrong built-in; choose the separate RG definition only in a separately approved design.[16]
2. Check the planned RG's effective assignment set (parents **and** direct assignments) and initiative members for that tag. Check matching resource types, selectors and effects. Treat an inherited deny or a reliable `modify`/inherit tag control that already meets the requirement as covered. If covered, show the existing control and skip the new assignment. If no tag is both required and missing, stop here; don't create a gap for the demo.[14][16][34]
3. If the requirement really is missing, review and approve the planned scope and test resources, then create or select a disposable RG, e.g. `rg-ep05-policy-demo`. Recheck for direct policy before assigning. In **Policy > Assignments > Assign policy**, choose the exact RG as Scope and the built-in **Require a tag on resources**. Name the assignment `ep05-require-workload`, set **Tag Name** to `Workload`, and set **Policy enforcement: Disabled** (`DoNotEnforce`) to capture compliance without enforcing a deny. This built-in checks presence, not a permitted set of values, and doesn't require a managed identity or remediation.[14][16]
4. Use the [tag proof checklist](lab/policy-evidence.md#show-one-tag-requirement) to inspect the audit-only trial and review its impact. Only with separate approval, change this assignment to **Enabled** (`Default`) and show one untagged control request denied by the new assignment and a tagged equivalent request accepted. Check the error names the expected assignment; an unrelated policy denial is not proof. Don't change or exempt inherited policies to get the expected shot.[13][14][34]
5. Explain exceptions without granting one: an assignment `notScopes` exclusion keeps a subtree out of evaluation; an exemption is a scoped exception to a named assignment that appears as exempt. If one is needed in actual operations, document the owner, reason, approved scope and expiry, then revisit it. Don't confuse either with `DoNotEnforce` and don't use broad exclusions for a test.[14][15]

## Cost and cleanup

Read-only policy checks add no resources. Keep the tag proof to standalone NSGs in the disposable RG with no attached workloads, flow logs, VMs, diagnostic sinks or backup; the running platform's ingestion/retention and any enabled Defender or backup plans may still incur charges.[23][24]

After separate approval, remove only the assignment created for this demo and its named test resources, or remove the disposable RG only if you verified it contains nothing else. If you reused an existing assignment, leave it in place. Keep Online placement, logging and inherited monitoring/assessment intact. Continue to [episode 6](../06-ama-dcr/README.md).

## Sources

[12] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview — Data collection rules

[13] https://learn.microsoft.com/en-us/azure/governance/policy/overview — Azure Policy overview

[14] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure — Policy assignment properties

[15] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/exemption-structure — Policy exemption structure

[16] https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/tag-policies — Use Azure Policy to apply tags

[17] https://learn.microsoft.com/en-us/azure/update-manager/assessment-options — Azure Update Manager periodic assessment

[18] https://learn.microsoft.com/en-us/azure/backup/backup-overview — Azure Backup overview

[22] https://learn.microsoft.com/en-us/rest/api/policy-authorization/policy-assignments/list?view=rest-policy-authorization-2024-04-01 — Policy assignment REST API

[23] https://azure.microsoft.com/en-us/pricing/details/monitor — Azure Monitor pricing

[24] https://azure.microsoft.com/en-us/pricing/details/backup — Azure Backup pricing

[28] https://learn.microsoft.com/en-us/azure/governance/policy/how-to/remediate-resources — Deploy or modify policy remediation

[29] https://github.com/Azure/alz-bicep-accelerator/tree/v2.6.0 — Bicep starter release v2.6.0

[30] https://github.com/Azure/accelerator-bootstrap-modules/tree/v7.3.4 — Bootstrap v7.3.4 source

[31] https://www.powershellgallery.com/packages/ALZ/7.1.5 — ALZ PowerShell module 7.1.5

[34] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/effect-basics — Azure Policy effects
