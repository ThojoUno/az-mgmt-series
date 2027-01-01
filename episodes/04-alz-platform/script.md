# Deploy the landing zone before moving a workload into it

**Length:** about 8 minutes. **Evidence:** the repo records both Azure DevOps deliveries on December 30, 2026 with accelerator **v2.6.0**, bootstrap **v7.3.4**, ALZ PowerShell **7.1.5**. This exact guide has not been rerun against Azure.[29][30][31]

## 0:00 Hook — green isn't a preview

> **Screen:** Show the green first CI run and zoom into `Skipping the What-If check…` from the real log. If only an earlier capture is available, label it as such.

This passed. It didn't preview every deployment. When a child management group doesn't exist yet, some checks can't run. Let's find out what the pipeline did see, and what we're still being asked to approve.[9][30]

## 0:45 One lab subscription, two separate moves

> **Screen:** Both diagrams from [episode 2](../02-plan-your-landing-zone/lab/decision-sheet.md). Then show the empty placement lists in generated Bicep parameters, and the lab subscription temporarily under the intermediate root.

The accelerator recommends four platform subscriptions; two is the documented minimum for the small-business scenarios.[5][26]
Our one-subscription setup is a tested lab exception. It uses the same subscription for both required inputs. The generated files initially try to place it in two groups. Empty both lists. The temporary move to the new root gives the pipeline access. Online comes later.

## 2:10 Review the changes that can cost or block you

> **Screen:** Show `network_type: none`, retention and daily cap, and the policy exclusion diff beside any matching RBAC exclusion.

We aren't deploying a hub, firewall, gateways, Bastion or a DDoS plan. We don't want an inherited policy trying to enable DDoS when there's no plan, or enrolling disposable VMs in backups. We're keeping VM monitoring and update assessment. The accelerator owns the shared workspace, agent identity and collection rules. We won't hand-build a second set.

## 3:20 A checked PR, then a separate approval

> **Screen:** Generated Azure DevOps CI logs, then a scoped local what-if from the same PR. Show preview gaps and the approval on the apply service connection. Cut the wait to the completed pipeline run.

Review the compile, the what-if for scopes that already exist, and the diff. Say what still isn't covered. If there's a gap we can't accept, don't merge. After merge, delivery waits at the apply connection. Approval is for this diff, not a standing yes to every subsequent change.[9][25]

## 4:55 Verify what's real

> **Screen:** Management groups, then the deployed logging resource group. Open the workspace Overview and Usage and estimated costs, the user-assigned agent identity's Overview, then the VM Insights, Change Tracking and Defender for SQL DCRs. Open Data sources and Destinations, not just a list of resource names.

Here's the workspace at the region and retention we asked for. Here's the identity the accelerator created for the agent. These are the three baseline DCRs. Compare their IDs and destinations with the generated policy parameters. This proves the resources are there and wired in the configuration, not that any VM is sending logs yet.[12]

## 6:15 Online goes last

> **Screen:** Show the second PR's Online placement, its checked diff and reviewed what-if. Cut to the actual subscription parent after delivery, then the populated handoff.

Now place the subscription under Online. On the second preview, start with creates and deletes. Some policies can look modified because Azure supplies fields we didn't set. Read the diff instead of treating the number as a verdict. After separate approval, check the actual parent and read the effective assignments. If the subscription didn't move, a green pipeline doesn't fix it. Next episode: tell inherited policy apart from the one workload rule we actually need.

**Before recording:** Follow the [verification sheet](lab/deployment-evidence.md); capture real resource and pipeline views, not expected output. Show the relevant part of the screen rather than keeping the camera on. No telemetry or compliance claims without corresponding evidence.

Sources checked December 31, 2026.

## Sources

[5] https://azure.github.io/Azure-Landing-Zones/accelerator/0_planning — ALZ accelerator planning

[9] https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deploy-what-if — Bicep what-if

[12] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview — Data collection rules

[25] https://learn.microsoft.com/en-us/azure/devops/pipelines/process/approvals?view=azure-devops — Azure Pipelines approvals

[26] https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/platform-subscriptions — Platform subscriptions

[29] https://github.com/Azure/alz-bicep-accelerator/tree/v2.6.0 — Bicep starter release v2.6.0

[30] https://github.com/Azure/accelerator-bootstrap-modules/tree/v7.3.4 — Bootstrap v7.3.4 source

[31] https://www.powershellgallery.com/packages/ALZ/7.1.5 — ALZ PowerShell module 7.1.5
