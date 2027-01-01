# Episode 7: video description

Before publishing: update chapter times, use the recorded results rather than the expected results, and add links to Episodes 6 and 8.

## Title

Associate an existing Azure Monitor DCR at scale with Azure Policy

## Description

```text
Two Azure VMs already have the Azure Monitor Agent. Only one has the extra data collection rule that collects Windows events and Linux syslog. Let's close that gap without reinstalling the agent or rebuilding our Azure landing zone.

You'll learn how to:
- Reuse the DCR and shared workspace already in your test landing zone
- Assign built-in policies that create only an association to that rule
- Separate a policy assignment's identity from the agent's existing identity
- Remediate an existing VM and understand what happens on an in-scope create or update
- Prove a fresh Windows event and a fresh Linux syslog message reached the workspace

CHAPTERS
0:00 Both VMs have an agent. One is missing a rule.
0:50 Use what the landing zone already deployed
2:00 Two identities, two jobs
3:15 Assign the link, not the initiative
4:30 Remediate the existing Windows VM
6:20 Compliant isn't the same as reporting
7:30 Wrap

TRY THE LAB
Bicep, lab guide and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/07-ama-at-scale
Continue in the test landing zone from Episodes 4–6. This lab has no new VMs or workspace. The retained resources and their telemetry may still incur charges; follow the lab guide for retention and cleanup.

MICROSOFT DOCS
DCR associations: https://learn.microsoft.com/azure/azure-monitor/data-collection/data-collection-rule-associations
Remediation: https://learn.microsoft.com/azure/governance/policy/how-to/remediate-resources
Azure Policy DeployIfNotExists: https://learn.microsoft.com/azure/governance/policy/concepts/effect-deploy-if-not-exists

#Azure #AzurePolicy #AzureMonitor
```
