# Episode 1: From empty to governed

This is a **read-only preview**, filmed after episode 11 and published first. It shows what the series builds, not how to install it. No Azure access or resources are needed to follow along. If you already have read access to a completed lab, use it to compare the screens; otherwise, pause on the recording.

## Follow one workload

1. **Placement:** In Management groups, find the workload subscription under **Landing Zones > Online**. In Policy, open one assignment inherited from its parent chain and note the assignment scope, not just the display name. An assignment at a management group reaches its descendants, subject to exclusions and exemptions.[2][14][15]
2. **Monitoring:** Find the workload VM's Azure Monitor Agent extension and data collection rule associations, then look for the same VM in `Heartbeat` in the shared workspace. An extension, association, and row prove different things: installation, configured collection, and data arrival.[11][12]
3. **Patching:** In Azure Update Manager, compare the machine's periodic assessment setting with its maintenance schedule. Assessment checks for available updates; it is not a patch run.[17]
4. **Alerting:** In Monitor, open an existing AMBA rule, then the routing configuration and a recorded alert instance if one is available. A rule is configuration; a fired alert and a delivered notification are separate evidence.[32][35]

Use the [preview checklist](lab/preview-checklist.md) to note what you could verify and which episode fills each gap. Do not create a VM, induce a failure, trigger a deployment, or send a test notification for this preview.

## Cost and cleanup

Watching or inspecting an existing lab adds no infrastructure. That lab can still incur charges for its VMs, log ingestion and retention, and alerts.[23]

There is nothing to remove. Leave the working environment intact for the remaining episodes. Start the build with [episode 2's decision sheet](../02-plan-your-landing-zone/README.md).

## Sources

[2] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups — Management groups and subscriptions

[11] https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-overview — Azure Monitor Agent

[12] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview — Data collection rules

[14] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure — Policy assignment properties

[15] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/exemption-structure — Policy exemption structure

[17] https://learn.microsoft.com/en-us/azure/update-manager/assessment-options — Azure Update Manager periodic assessment

[23] https://azure.microsoft.com/en-us/pricing/details/monitor — Azure Monitor pricing

[32] https://learn.microsoft.com/en-us/azure/azure-monitor/alerts/alerts-overview — Azure Monitor baseline alerts overview

[35] https://github.com/Azure/azure-monitor-baseline-alerts — AMBA repository
