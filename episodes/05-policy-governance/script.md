# Azure Policy: read what you inherited before adding another rule

**Length:** about 7 minutes. **Evidence:** the repo observed inherited monitoring and assessment on the pinned lab path (Bicep accelerator **v2.6.0**, bootstrap **v7.3.4**, ALZ PowerShell **7.1.5**). This exact guide and the tagging proof were not rerun; record the new proof only if the conditions are met.[29][30][31]

## 0:00 Hook — the assignment isn't where you think

> **Screen:** Open Policy at the lab subscription, then click the inherited monitoring assignment to show its higher source scope.

I didn't assign VM monitoring at the subscription. It's still in effect here. The subscription is under Online, and the assignment lives above it. Before I add a rule, I want to see who's already doing that job.[13][14]

## 0:50 Prove inheritance without reassigning anything

> **Screen:** Show the subscription's Online parent, then the effective assignment list from the [read-only check](lab/policy-evidence.md). Open initiative members, parameters and compliance. Compare `Deploy-VM-Monitoring` with the verified workspace, identity and DCRs. Show `Enable-AUM-CheckUpdates` separately.

A default CLI list didn't show all inherited assignments in our rehearsal. This API view tells me which assignments apply to the subscription and which scope owns them. Then I look at exclusions, exemptions and the parameters that tell me what the policy actually does.[14][15][22]
Monitoring's already owned by ALZ. Update assessment is too. Assessment is the check for missing updates; it isn't a patch schedule.[17]

## 2:10 Effects, scope and exceptions

> **Screen:** Show an actual applicable audit, deny, modify or deploy-if-not-exists example when available. Then show the agreed lab omissions and a labeled exemption diagram.

Audit reports. Deny can reject a request. Modify can add or change selected properties. Deploy-if-not-exists can deploy a missing related resource after evaluation. A compliant result depends on what was assessed and when; an assignment listing isn't that result.[13][28][34]
We opted out of automatic VM backup for this disposable lab, and we have no DDoS plan to attach. The subnet NSG rule is something to build for, not switch off. Defender and Service Health have their own settings to check; we'll read that record before deploying AMBA.[18][29]
An exclusion on an assignment and an approved, expiring exemption aren't the same thing.[14][15]

## 3:45 Require one tag, if it's really missing

> **Screen:** Show the decision sheet and the effective policy list at the isolated workload RG. If `Workload` is already covered, show the existing control and skip creation. If it isn't, show the built-in definition **Require a tag on resources** and the exact RG scope.

The team requires this tag. Is it already supplied or enforced? If yes, I'm done. If not, I can use the built-in rule. The scope is this resource group, not every resource in our one shared subscription.[14][16]

> **Screen:** Show Disabled enforcement and the control resource's compliance when evaluated. After approved enablement, show the untagged control error naming the assignment, then the accepted tagged NSG. Do not use a successful what-if as a substitute for the actual result.

First let policy evaluate without denying deployments. Then, after review, turn on enforcement. Same test resource type, same scope; the one difference is the tag. That shows this assignment is doing the work. If the test looks different today, read the error and show what actually happened.[13][14]

## 6:15 Close — hand off proof, not more infrastructure

> **Screen:** [Handoff](../../docs/platform-handoff.md) rows for monitoring and assessment; show the source scope and effect, not just a green status.

Later episodes reuse these assignments. We're not building a new logging foundation or adding another assessment policy. Next, we'll see exactly what the baseline collects and what it leaves out.

**Before recording:** Follow the [lab guide](README.md). Mark cases as observed, expected, or pending, and check the test scope before showing any apply step. Keep the application and portal work in the main frame.

Sources checked December 31, 2026.

## Sources

[13] https://learn.microsoft.com/en-us/azure/governance/policy/overview — Azure Policy overview

[14] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure — Policy assignment properties

[15] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/exemption-structure — Policy exemption structure

[16] https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/tag-policies — Use Azure Policy to apply tags

[17] https://learn.microsoft.com/en-us/azure/update-manager/assessment-options — Azure Update Manager periodic assessment

[18] https://learn.microsoft.com/en-us/azure/backup/backup-overview — Azure Backup overview

[22] https://learn.microsoft.com/en-us/rest/api/policy-authorization/policy-assignments/list?view=rest-policy-authorization-2024-04-01 — Policy assignment REST API

[28] https://learn.microsoft.com/en-us/azure/governance/policy/how-to/remediate-resources — Deploy or modify policy remediation

[29] https://github.com/Azure/alz-bicep-accelerator/tree/v2.6.0 — Bicep starter release v2.6.0

[30] https://github.com/Azure/accelerator-bootstrap-modules/tree/v7.3.4 — Bootstrap v7.3.4 source

[31] https://www.powershellgallery.com/packages/ALZ/7.1.5 — ALZ PowerShell module 7.1.5

[34] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/effect-basics — Azure Policy effects
