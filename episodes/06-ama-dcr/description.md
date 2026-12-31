# Episode 6: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab. The script's [Check before recording](script.md#check-before-recording) list isn't finished: the Windows events are still untested.
- Open the repo links while signed out.
- Release order: this comes after episode 5. Add links to the episode 4 and 8 videos.

## Title

Azure Monitor Agent Explained: DCRs and Associations

## Description

```text
Your Azure VM looks healthy: the agent is installed, heartbeats arrive, and you can see its CPU. But there's an error in its system log, and Azure has no idea. The agent isn't broken. Nobody told it to collect logs.

In this video we look at the three parts of Azure VM monitoring: the agent, the data collection rule (DCR), and the association that links them. We check what the Azure landing zone already collects, find what's missing, and add one small rule to fix it.

You'll learn how to:
- Find out what the Azure landing zone accelerator does and doesn't collect
- Add syslog and Windows events without editing the landing zone's rules
- Spot a rule that exists but isn't linked to anything
- Drop noisy messages before they're stored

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
The lab needs the landing zone from the earlier episodes, and costs money while it runs. Use a test subscription and delete it the same day.

MICROSOFT DOCS
Data collection rules: https://learn.microsoft.com/azure/azure-monitor/data-collection/data-collection-rule-overview
Troubleshoot the agent on Windows: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm
Collect syslog: https://learn.microsoft.com/azure/azure-monitor/vm/data-collection-syslog
Troubleshoot the agent on Linux: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm

#Azure #AzureMonitor #LogAnalytics
```
