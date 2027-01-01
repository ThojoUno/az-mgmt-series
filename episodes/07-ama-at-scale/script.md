# Associate an existing Azure Monitor DCR at scale with Azure Policy

**Length:** about 8 minutes
**Promise:** add a workload data collection rule to existing VMs with policy, without repeating the landing zone's monitoring setup.
**Status:** fresh heartbeats and the before-state were captured on the existing test VMs. Policy deployment, remediation and the after-state still need a test-tenant run. Show the actual outputs and timings, not expected results as evidence. Use the [lab guide](README.md) and [platform handoff](../../docs/platform-handoff.md).

## 0:00 Both VMs have an agent. One is missing a rule.

> **Screen:** show the [fresh heartbeat query](queries/heartbeat.kql), then `dcr-ep06-events` > Resources. Use the captured contrast: Linux linked; Windows absent. Mask resource and subscription IDs.

Both VMs already report to the landing zone workspace. But the rule we made for Windows events and syslog is only linked to the Linux VM. Windows has a fresh heartbeat but isn't linked to this event rule. A heartbeat doesn’t prove the event you need is being collected. That's the gap we're checking.

## 0:50 Use what the landing zone already deployed

> **Screen:** the [association coverage diagram](media/01-association-coverage.png), then inherited `Deploy-VM-Monitoring` and the two existing test VMs in the workload resource group from the private handoff.

Episode 4 deployed the platform and Episode 5 showed which policies our subscription inherits. `Deploy-VM-Monitoring` gave these machines their agent, identity and baseline links. We're not assigning it again. We’re using the two test VMs we already have. No replacements, and no change to their inherited baseline.

We can link one VM by hand. At scale, this policy checks for the association to **this exact existing rule**. An association to a different rule doesn't satisfy that policy, but it may already collect the same events. Check sources, filters and destinations across the scope first. Don't remediate a machine just because policy says it lacks this exact link.

## 2:00 Two identities, two jobs

> **Screen:** [two kinds of identity](media/03-two-identities.png); the already attached ALZ identity versus the policy identity on one Episode 7 assignment.

The identity on the VM is the agent's. We leave it alone. Each new policy assignment has its own system-assigned identity to deploy the association. It doesn't go on the VM.

Our Bicep grants those principals Monitoring Contributor only on the workload resource group, plus Reader on the rule itself. No subscription-wide grant and no workspace grant. The built-in lists two monitoring roles; for this lab we're using the role that already covers deployment and association writes. Check that narrow grant in the test tenant before filming.

## 3:15 Assign the link, not the initiative

> **Screen:** `lab/policy.bicep`; show two definitions, one rule ID, the RG scope, and the VM type selector. Preview the lab assignments in `DoNotEnforce`; after those identities exist, preview the scoped grants separately with the actual principal IDs.

One built-in is for Windows, one is for Linux. Both point to `dcr-ep06-events` in `rg-ep06-events-rule`. The first preview doesn’t try to guess a principal ID that Azure hasn’t created yet. Neither policy installs AMA or makes another rule or workspace. We're starting with `DoNotEnforce`: let them evaluate without automatically writing links.

## 4:30 Bring the existing Windows VM into scope

> **Screen:** Policy > Compliance. Expected: the existing Linux VM is compliant with the Linux assignment; the existing Windows VM is noncompliant with the Windows assignment. Compare the [coverage query](queries/coverage.kql) before and after.

The Linux link I made by hand already satisfies the policy. Policy checks the destination rule ID, not who linked it. Windows doesn't have that link. A scan shows that; a scan doesn't fix it.

> **Screen:** Create one remediation task for `ep07-windows-events`, then inspect its deployment and Windows' exact association. Cut the wait.

Run remediation for the Windows assignment only. In normal enforcement mode, a new or updated in-scope VM can get the link after provisioning without that manual task. Today we leave enforcement off and compare the two existing VMs. This RG assignment won't follow a VM into a different resource group. Episode 12 covers new workload onboarding end to end.

## 6:20 Compliant isn't the same as reporting

> **Screen:** Use the [lab guide](README.md#4-prove-fresh-data-in-the-shared-workspace) to write a fresh Windows event and Linux syslog message. Use the same new marker in both workspace queries.

Policy sees a link. That doesn't tell you whether today's log made it. I wrote a new Application error on Windows and a new syslog error on Linux. Now check `Event` and `Syslog` in the shared workspace for that marker, not an old row or a heartbeat. Show the two real results if they arrive; if not, troubleshoot before calling the demo done.

## 7:30 Wrap

Leave the platform alone. Assign policies for the one extra rule, remediate what's missing, then check the actual data. Keep the VMs, rule, links and policies for the next labs. Next time we'll trace why a VM that should be reporting isn't.

---

## Title and thumbnail

- **Title:** Associate an existing Azure Monitor DCR at scale with Azure Policy
- **Alternative:** Azure Policy: Fix a Missing DCR Link Without Reinstalling AMA
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). “One missing link.”
- **Short:** “Compliant isn't the same as reporting” — show a fresh event and its proof row.

## Check before recording

- [ ] Both VMs already have the inherited baseline and a recent heartbeat.
- [ ] Test the two association assignments and scoped grants live in the approved tenant. Confirm `DoNotEnforce` and capture real compliance evidence for both VMs.
- [ ] The one Windows remediation succeeds. Its new association targets exactly the Ep6 DCR, and the Linux association hasn't been replaced or duplicated.
- [ ] Both fresh markers appear in the shared workspace. Record the actual time and redact IDs.
- [ ] If showing automatic onboarding as a bonus, test it under `Default` on an eligible create or update in this RG, then restore `DoNotEnforce` before Episode 8. Otherwise present it as documented behavior, not demo evidence.

## Sources

Checked December 31, 2026. The documented roles and behavior are not evidence of a successful run in this tenant.

| Claim | Source |
|---|---|
| Association-only Windows and Linux built-ins; compliance checks the exact ID | [Microsoft Learn policy reference](https://learn.microsoft.com/en-us/azure/virtual-machines/policy-reference); published [Windows definition](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Monitoring/AzureMonitor_DCRA_Windows_DINE.json) and [Linux definition](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Monitoring/AzureMonitor_DCRA_Linux_DINE.json) |
| RG scope, many-to-many associations, and remediation for existing resources | [DCR associations](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-associations) |
| `DeployIfNotExists` triggers and periodic scans; managed identity performs remediation | [Policy effect](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/effect-deploy-if-not-exists); [Remediation](https://learn.microsoft.com/en-us/azure/governance/policy/how-to/remediate-resources) |
| Resource type selector and `DoNotEnforce` still permitting explicit remediation | [Assignment structure](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure) |
| Monitoring Contributor includes DCRA write and resource group deployment actions | [Built-in monitoring roles](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/monitor) |
| DCR associations appear in Resource Graph's `InsightsResources` table | [Supported Resource Graph tables](https://learn.microsoft.com/en-us/azure/governance/resource-graph/reference/supported-tables-resources) |
| `Event` and `Syslog` collection for guest events | [Windows events](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/data-collection-windows-events) and [Syslog](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/data-collection-syslog) |
