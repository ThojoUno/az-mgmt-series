# Episode 0: What does our Azure landing zone actually cost?

[Script](script.md) · [Video description](description.md) · [Workspace usage query](queries/logs.kql)

Optional cost walkthrough **after the ALZ and AMBA deployments (episodes 4 and 10–11)**. It uses the existing series platform. No lab deployment, policy assignment, test public IP, or alert creation. If the platform doesn't exist yet, watch the recorded walkthrough instead.

Use the test subscription and existing workspace in the [platform handoff](../../docs/platform-handoff.md). In **Cost Management → Cost analysis**, select the subscription and a date range covering the deployment and a normal day of use. Group by **Resource**, then by **Meter**. Note which charges are for disposable workload VMs versus the platform, and whether billing data is current enough to conclude anything.

1. Compare the ALZ settings for expensive optional networking with the actual resource inventory. A disabled feature in a settings file is not evidence that nothing is running.
2. In the existing Log Analytics workspace run [the usage query](queries/logs.kql). Compare ingestion by table and billable flag; use Cost Management for the financial outcome.
3. Compare the existing Service Health/AMBA rules and alert types with their pricing. Never create a second rule for this demonstration.
4. In **Azure Policy**, inspect an already-effective assignment and its scope. A deny rule constrains resources; it does not cap consumption on allowed resources. Inspect a budget if one already exists; a budget notification does not stop spending.

**Success:** classify each displayed meter as platform, workload, or unknown; explain what could make it billable; identify one cost the demo intentionally avoided. A displayed zero is a dated observation for that scope, not a promise. There is nothing to clean up.

Sources: [Cost analysis](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/quick-acm-cost-analysis), [budgets](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/tutorial-acm-create-budgets), [Azure Monitor pricing](https://azure.microsoft.com/en-us/pricing/details/monitor/), [ALZ sample scenarios and estimates](https://azure.github.io/Azure-Landing-Zones/accelerator/starter-terraform/scenarios/).
