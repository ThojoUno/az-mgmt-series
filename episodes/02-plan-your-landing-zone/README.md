# Episode 2: Plan your landing zone

Complete the [one-page decision sheet](lab/decision-sheet.md) before installing anything. If you're watching without a tenant, fill it in with roles and example names. If you will build the lab, use a dedicated test tenant and a disposable subscription, and inventory any existing deployments, policy and access before agreeing to move it.

## Make the decisions in order

1. **Hierarchy and scope.** Pick a parent for the ALZ intermediate root and a unique management group ID prefix. Group subscriptions by policy needs, not reporting lines.[2]
2. **Subscriptions and placement.** The accelerator recommends four platform subscriptions: Management, Connectivity, Identity and Security, separate from workloads. The documented small-business minimum is two platform subscriptions.[5][26] The series uses one test subscription for both required inputs (Management and Connectivity), with Identity and Security unset. The platform management groups still exist but hold no subscription. Enter the sequence: no automatic move during bootstrap → temporary intermediate root for pipeline access → Online through a second PR after logging exists. This is a tested lab adaptation, not the documented minimum and not a production recommendation.
3. **Location and naming.** Choose one primary region for this lab and set `network_type: none`. No hub firewall, VPN/ExpressRoute gateway, Bastion or DDoS plan. Use a short naming pattern with resource type, purpose and region, e.g. `rg-alz-logging-eastus`. Keep the generated logging names unless you also account for every reference in the policy parameters.[3]
4. **Tags and policy.** Agree which tags are required and at which scope. Start with four candidates: owner, cost center, environment and workload. Pick audit, add or require for each; don't assume tags on a resource group flow to its resources. Episode 5 inspects the actual assignments before enforcing any missing requirement in an isolated workload scope.[4][16]
5. **Access, logs and review.** Choose the private Azure DevOps project and deployment approver. Set a regional Cost Management budget and deliberately choose workspace retention and a daily ingestion cap (or document why it is uncapped). Decide how to review VM Backup, Defender, DDoS and service health parameters before Online placement. Set an explicit stop if placement would affect an unrelated workload.

**Ready for [episode 3](../03-alz-bootstrap/README.md) when:** the sheet names the tenant role, subscription roles and move order, unique hierarchy, region, naming, tag decisions, logging settings, pipeline owner/approver, and cost ceiling. See the repo's [planning notes](../../.claude/skills/alz-accelerator/references/decisions.md) for tested assumptions. Episode 4 fills in the resource outputs in the [platform handoff](../../docs/platform-handoff.md).

## Cost and cleanup

The worksheet costs nothing. Estimate regional prices for log ingestion and retention, any paid Azure DevOps jobs, and the workload resources used later. A buffer in the budget isn't a cap on Azure charges; a workspace ingestion cap affects collection, not other services.[8][23]

No Azure resources were created. Keep the sheet for episode 3.

## Sources

[2] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups — Management groups and subscriptions

[3] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming — Naming conventions

[4] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/azure-best-practices/resource-tagging — Tagging strategy

[5] https://azure.github.io/Azure-Landing-Zones/accelerator/0_planning — ALZ accelerator planning

[8] https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs?view=azure-devops — Azure Pipelines parallel jobs

[16] https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/tag-policies — Use Azure Policy to apply tags

[23] https://azure.microsoft.com/en-us/pricing/details/monitor — Azure Monitor pricing

[26] https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/platform-subscriptions — Platform subscriptions
