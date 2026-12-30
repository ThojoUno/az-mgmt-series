# Episode 6: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.
- Release order: this is the third video. Add a link to the episode 8 video.

## Title

Azure Monitor Agent Explained: DCRs and Associations

## Description

```text
The Azure Monitor Agent says "Provisioning succeeded", but Log Analytics is empty. The agent usually isn't broken. Nobody told it what to do.

In this video we build all three parts of Azure VM monitoring: the agent, the data collection rule (DCR), and the association that links them. We leave the association out first, so you can see what a quiet VM looks like, and then fix it.

You'll learn how to:
- Tell which rules a VM follows and where its data goes
- Check from inside the VM whether the agent has downloaded its rules
- Drop noisy events before they reach your workspace
- Find out what the Azure landing zone accelerator does and doesn't collect

CHAPTERS
0:00 Agent installed, no data
0:40 The three parts
2:00 Inside a data collection rule
3:30 Many machines, many rules
4:30 Demo: agent without an association
6:00 Demo: connect it
7:45 Identity, endpoints and network
8:45 What your landing zone already does
9:45 Three questions for a quiet VM

TRY THE LAB
Bicep code, lab guide and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/06-ama-dcr
The lab costs money while it runs. Use a test subscription and delete it the same day.

MICROSOFT DOCS
Data collection rules: https://learn.microsoft.com/azure/azure-monitor/data-collection/data-collection-rule-overview
Troubleshoot the agent on Windows: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm
Troubleshoot the agent on Linux: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm
VM insights Map retirement: https://learn.microsoft.com/azure/azure-monitor/vm/vminsights-maps-retirement

#Azure #AzureMonitor #LogAnalytics
```
