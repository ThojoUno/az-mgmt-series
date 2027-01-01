# Episode 6: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab. The script's [Check before recording](script.md#check-before-recording) list isn't finished.
- Open the repo links while signed out.
- Release after Episode 5. Add links to the Episode 4 and 7 videos.

## Title

Azure Monitor Agent Explained: DCRs and Associations

## Description

```text
Your Azure VM looks healthy: the agent is installed, heartbeats arrive, and you can see its CPU. But there's an error in its system log that isn't in the workspace. The agent isn't broken. None of the linked rules asked for syslog.

In this video we look at the three parts of Azure VM monitoring: the agent, the data collection rule (DCR), and the association that links them. We check what the Azure landing zone already collects, find what's missing, and add one small rule to fix it.

You'll learn how to:
- Find out what the Azure landing zone accelerator does and doesn't collect
- Create one extra rule for syslog and Windows events, using the existing shared workspace
- Spot a rule that exists but isn't linked to anything
- Link Linux once, prove the filter with a fresh marker, and save Windows for the next episode

CHAPTERS
0:00 Healthy VM, missing logs
0:40 The three parts
1:50 What your landing zone already gives you
3:15 Inside the new rule
4:30 Demo: a rule with no machines
5:30 Demo: connect it
7:15 Why small rules
8:00 Identity, endpoints and network
9:00 Three questions for missing data

TRY THE LAB
Bicep code, lab guide and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/06-ama-dcr
Use the existing test landing zone from Episodes 4 and 5 and reuse your approved Windows and Linux test VMs. The retained workload may incur compute, network, disk and ingestion charges. Keep the selected VMs and rule for Episodes 7–12; see the platform handoff for retention and cleanup.

MICROSOFT DOCS
Data collection rules: https://learn.microsoft.com/azure/azure-monitor/data-collection/data-collection-rule-overview
Troubleshoot the agent on Windows: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm
Collect syslog: https://learn.microsoft.com/azure/azure-monitor/vm/data-collection-syslog
Troubleshoot the agent on Linux: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm

#Azure #AzureMonitor #LogAnalytics
```
