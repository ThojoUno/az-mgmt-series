# Episode 4: Deploy the ALZ platform and place the lab subscription

**Start with:** the private generated Azure DevOps repo and bootstrap from [episode 3](../03-alz-bootstrap/README.md). Work only in that repo for changes to the platform. The supported delivery path here is Microsoft's ALZ Bicep accelerator and its generated check and deployment pipelines, not standalone templates in this series repo.[20]

**Rehearsed in the repo:** on December 30, 2026, Bicep accelerator **v2.6.0**, bootstrap **v7.3.4** and ALZ PowerShell **7.1.5** deployed through Azure DevOps, then placed the lab subscription in Online in a second PR.[29][30][31] This exact write-up was not rerun against Azure.

If the lab already has this accelerator-managed platform, skip the first delivery and verify the existing resources in step 3. If placement also matches, verify and record it without another move. Repair gaps through the owning repo, not by deploying a parallel platform.

## 1. Make a first platform PR, with no final subscription placement

1. Confirm the lab tenant, the subscription's original parent and the new intermediate root. Inventory what would inherit policy on a move. If unexpected workloads are present, stop. Because bootstrap moves were off, have the authorized lab operator **separately approve** putting the subscription directly under the intermediate root before the first pipeline check. In **Management groups**, open the lab subscription's current parent, select the subscription, and use **Move** to choose the intermediate root. Verify the change without adding broader pipeline roles. This is for pipeline visibility, **not** the final Online placement.[33]
2. In a branch off generated `main`, set `subscriptionsToPlaceInManagementGroup: []` in both `templates/core/governance/mgmt-groups/platform/platform-management/main.bicepparam` and `templates/core/governance/mgmt-groups/platform/platform-connectivity/main.bicepparam`. Inspect every placement list, including Online: none should place the lab subscription on this PR. Bootstrap's move switch alone doesn't clear the two generated lists. Leave the platform groups in the hierarchy.
3. Verify that `network_type: none` yielded the intended generated steps and that the PR won't create a firewall, VPN or ExpressRoute gateways, Bastion or DDoS plan. The lab does not need hub networking. One subscription hosts both the shared logging resources and later workloads; this is a tested exception. The recommended four platform subscriptions and documented two-subscription small-business minimum are shown in the [decision sheet](../02-plan-your-landing-zone/lab/decision-sheet.md).[5][26]
4. In `templates/core/logging/main.bicepparam`, set `parLogAnalyticsWorkspaceLogRetentionInDays` and `parLogAnalyticsWorkspaceDailyQuotaGb` from the decision sheet. Check the primary region; preserve the generated names and the shared workspace IDs in the policy parameters. If saved queries are required and customer-managed query storage isn't, apply the minimal `forceCmkForQuery` change to the **generated** `templates/core/logging/main.bicep` described in the [known issues](../../.claude/skills/alz-accelerator/references/known-issues.md). Don't create a second workspace to work around it.
5. Review policies **before** their scope reaches the workloads. See [episode 5's review table](../05-policy-governance/README.md#1-compare-with-the-accelerator-policy-plan). For this no-hub, no-backup demo, leave out `Deploy-VM-Backup` and `Enable-DDoS-VNET` where assigned, and decide on `Deploy-MDFC-Config-H224` and `Deploy-SvcHealth-BuiltIn` rather than deploying their email placeholders. Apply each approved omission in the generated `managementGroupExcludedPolicyAssignments` and mirror it in the matching `main-rbac.bicepparam` wherever `parManagementGroupExcludedPolicyAssignments` exists. Keep `Deploy-VM-Monitoring` and `Enable-AUM-CheckUpdates`. Check against the pinned Bicep source and [repo guidance](../../.claude/skills/alz-accelerator/references/known-issues.md#policies-to-decide-on).[29]
6. Run the local repo checker, read the PR file diff and confirm the apply connection approval exists before merging. Don't push directly to `main`.

```bash
python3 "<series-repo>/.claude/skills/alz-accelerator/scripts/preflight.py" --repo "<generated-repo-clone>"
```

## 2. Preview what can be previewed, then deliver

Open the CI logs. The first run can show green while skipping dependent what-ifs because child groups do not exist. Use the [deployment evidence sheet](lab/deployment-evidence.md) to compile and take read-only what-ifs for steps with existing scopes. Mark each skipped/unavailable scope; a compile is not a what-if, and a what-if doesn't account for policy side effects or every deployment-stack removal. If any missing preview is material to your approval decision, stop.[9][10]

Review builds and the accessible preview results, compare the merged diff to what was previewed, and approve the generated delivery run only after the operator accepts the known gaps, changes and costs. Merge starts delivery; approval is on the apply connection. The first delivery took about an hour in the rehearsal, not a promised duration. If a step fails, inspect the error; the pinned pipeline retried a transient authorization failure on a management group it had just created. A persistent error needs diagnosis, not a broader role. See [pipeline notes](../../.claude/skills/alz-accelerator/references/pipeline.md).[25][30]

## 3. Verify the platform while the subscription is under the root

Use the [verification steps](lab/deployment-evidence.md#verify-the-deployed-resources) to open the actual logging resource group, workspace, managed identity and three DCRs. Compare their resource IDs, parameters and data flows with the intended configuration; confirm the monitoring assignment points to the resources that exist. Verify the hierarchy too. No VM is required here: resources and policy inputs are proof of configuration, not proof of ingestion.[12]

## 4. Place the subscription in Online in a second PR

Only after the workspace, identity and baseline DCRs are verified, edit `templates/core/governance/mgmt-groups/landingzones/landingzones-online/main.bicepparam`: set `subscriptionsToPlaceInManagementGroup: ['<lab-subscription-id>']` in the Online configuration. Keep the two platform lists empty and leave the bootstrap move setting unchanged. Run preflight again, open the PR, and look for one intended placement change in the what-if. Review creates/deletes first, then compare any edits and unresolved properties with the PR. Don't dismiss every changed policy as noise or approve unexpected deletions. The rehearsal's second delivery still reran the platform steps.

Merge and approve that separate delivery only after review. Verify **Landing Zones > Online > lab subscription** in Management groups. In Policy, confirm `Deploy-VM-Monitoring` and `Enable-AUM-CheckUpdates` are visible for the lab scope (step-by-step in [episode 5](../05-policy-governance/README.md)); resolve any missing or excluded assignment before relying on it. Fill the [platform handoff](../../docs/platform-handoff.md) using observed outputs, not generated guesses: lab subscription, intermediate root and Landing Zones MG IDs, actual Online parent ID, logging RG/workspace resource ID/region, agent identity resource ID, three baseline DCR resource IDs, effective monitoring and assessment assignment IDs, and tested versions. Mark any policy check still pending for episode 5.

## Cost and cleanup

Monitor workspace ingestion and retention, any enabled Defender plan or solution, and pipeline minutes. `network_type: none` avoids the expensive hub defaults; it doesn't make monitoring free.[8][23]

Keep the foundation for episodes 5–13. If stopping here, inventory named lab resources and stacks, check locks and dependencies, and get separate approval for moving the subscription and removing anything. Don't use `Remove-PlatformLandingZone` as a shortcut: the pinned [cleanup notes](../../.claude/skills/alz-accelerator/references/known-issues.md#cleanup) explain its subscription-wide default. Never delete the whole lab subscription's contents to undo one episode.

## Sources

[5] https://azure.github.io/Azure-Landing-Zones/accelerator/0_planning — ALZ accelerator planning

[8] https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs?view=azure-devops — Azure Pipelines parallel jobs

[9] https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deploy-what-if — Bicep what-if

[10] https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deployment-stacks — Deployment stacks

[12] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview — Data collection rules

[20] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/implementation-options — Platform deployment options

[23] https://azure.microsoft.com/en-us/pricing/details/monitor — Azure Monitor pricing

[25] https://learn.microsoft.com/en-us/azure/devops/pipelines/process/approvals?view=azure-devops — Azure Pipelines approvals

[26] https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/platform-subscriptions — Platform subscriptions

[29] https://github.com/Azure/alz-bicep-accelerator/tree/v2.6.0 — Bicep starter release v2.6.0

[30] https://github.com/Azure/accelerator-bootstrap-modules/tree/v7.3.4 — Bootstrap v7.3.4 source

[31] https://www.powershellgallery.com/packages/ALZ/7.1.5 — ALZ PowerShell module 7.1.5

[33] https://learn.microsoft.com/en-us/azure/governance/management-groups/manage — Management group operations
