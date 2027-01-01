# Plan your Azure landing zone before you deploy it

**Length:** about 5 minutes. **Goal:** finish a one-page decision sheet. No Azure changes. Screen first, camera small or off.

## 0:00 Hook — the wrong parent is more than a naming mistake

> **Screen:** Slide with two identical subscriptions under different management groups. Highlight the policies above each.

If I move this subscription, I change what rules it inherits. I'd rather make that decision on paper once than learn it from a failed deployment.[2][14]

## 0:40 Two layouts, two purposes

> **Screen:** Show the two diagrams in the [decision sheet](lab/decision-sheet.md) side by side. Highlight the four platform subscriptions, then trace the lab's one subscription from its starting parent to the intermediate root and finally to Online.

Microsoft's accelerator recommends four platform subscriptions: management, connectivity, identity and security. Its documented small-business minimum is two.[5][26]
We're using one in an isolated test lab. It fills the management and connectivity inputs, but it won't sit in both groups. We'll put it under the new root so the pipelines can reach it, then move it to Online after logging exists. Don't copy this split into production.

## 1:55 Region, names and money

> **Screen:** Fill in one region, the management group ID prefix, `network_type: none`, and `rg-alz-logging-eastus` as an example.

Pick a region, a hierarchy name that won't collide, and a pattern people can read. Our lab needs no hub. That's a cost decision, not a claim that a real workload never needs one. Now pick log retention and a daily ingestion limit, and decide who checks the bill. Monitoring charges depend on usage.[23]

## 3:00 What's actually required?

> **Screen:** Fill in the four tag rows. Highlight the scope and the difference between report, add and deny.

Owner, cost center, environment, workload. They're useful for different reasons: who to call, who pays, where it runs and what it's part of. Decide which ones really have to be there. We'll inspect inherited policy first; if it already enforces a requirement, we'll reuse it. For one missing requirement we'll try Microsoft's built-in definition in an isolated workload scope.[16]

## 4:00 Who can change the platform?

> **Screen:** Fill in the private Azure DevOps project, approver and stop conditions. Don't show live settings.

Pick the person who reviews the plan and approves delivery. Write down when to stop: wrong tenant, unexpected existing resources, or a cost you haven't accepted. Next we'll turn the sheet into accelerator inputs. No workload deployments yet.

**Recording check:** Show the recommended and lab layouts together. Verify the tested exception and exact pins against the [repo planning notes](../../.claude/skills/alz-accelerator/SKILL.md). Do not imply the single-subscription lab is a Microsoft recommendation.

Sources checked December 31, 2026.

## Sources

[2] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups — Management groups and subscriptions

[5] https://azure.github.io/Azure-Landing-Zones/accelerator/0_planning — ALZ accelerator planning

[14] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure — Policy assignment properties

[16] https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/tag-policies — Use Azure Policy to apply tags

[23] https://azure.microsoft.com/en-us/pricing/details/monitor — Azure Monitor pricing

[26] https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/platform-subscriptions — Platform subscriptions
