# Episode 8: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.
- Release order: this is the first video. Add links to the episode 6 and 7 videos once they're out.

## Title

Azure VM Not Reporting to Azure Monitor? Here's the Fix

## Description

```text
The Azure Monitor Agent is installed, Azure says it succeeded, and there's still no data. Reinstalling it usually doesn't help.

In this video we take four silent or half-silent VMs, each broken in a different way, and find every fault with the same five checks: agent, identity, rule, network, and what the rule collects.

You'll learn how to:
- List the VMs that should be reporting but aren't
- Use the heartbeat to cut the search in half
- Spot an agent that's told to sign in with an identity its VM doesn't have
- Test the agent's network path from inside the VM
- Find out why a VM with a heartbeat is still missing your logs

CHAPTERS
0:00 Four agents installed, no app logs
0:40 The five checks
2:00 Find the silent VMs
3:00 VM 1: it can't sign in
4:50 VM 2: no rule
5:50 VM 3: blocked by the network
7:20 Same symptom, three causes
8:00 VM 4: a heartbeat, but the wrong data
9:20 Prove it's fixed
10:00 Wrap

TRY THE LAB
Four broken VMs in Bicep, the lab guide, queries and the check script:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/08-silent-vm
The check script only reads, so you can run it on your own Linux VMs. The lab costs money while it runs. Use a test subscription and delete it the same day.

MICROSOFT DOCS
Troubleshoot the agent on Linux: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm
Troubleshoot the agent on Windows: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm
Network endpoints the agent needs: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-network-configuration

#Azure #AzureMonitor #LogAnalytics
```
