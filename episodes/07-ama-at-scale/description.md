# Episode 7: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.
- Release order: this comes after episode 6. Add links to the episode 6 and 8 videos.

## Title

Onboard Azure VMs to Azure Monitor with Azure Policy

## Description

```text
Two servers in the same resource group, under the same policy. One set up its own monitoring. The other has no agent, no rules and no data. The difference is which one was created first.

In this video we use Azure Policy to give new VMs an identity, the Azure Monitor Agent and their data collection rules. Then we go back for the VMs that were there before the policy.

You'll learn how to:
- Assign the built-in monitoring initiative from code, with the roles it needs
- Tell the policy's identity and the agent's identity apart
- Add extra data collection rules, one small assignment each
- Remediate existing VMs in the right order
- Find VMs that policy calls compliant but whose agent can't sign in

CHAPTERS
0:00 Same policy, different result
0:40 What we're automating
1:40 Two identities, two jobs
3:10 The policy assignment
5:00 Demo: a new VM
6:40 Demo: the VM you already had
8:20 Compliant doesn't mean reporting
9:30 If you have a landing zone
10:30 Wrap

TRY THE LAB
Bicep code, lab guide, remediation script and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/07-ama-at-scale
The lab costs money while it runs and grants roles on the whole subscription. Use a test subscription, and follow the cleanup steps the same day.

MICROSOFT DOCS
Install the agent with Azure Policy: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-policy
Assign managed identities with policy: https://learn.microsoft.com/entra/identity/managed-identities-azure-resources/how-to-assign-managed-identity-via-azure-policy
Remediate non-compliant resources: https://learn.microsoft.com/azure/governance/policy/how-to/remediate-resources
VM insights Map retirement: https://learn.microsoft.com/azure/azure-monitor/vm/vminsights-maps-retirement

#Azure #AzurePolicy #AzureMonitor
```
