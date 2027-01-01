# Episode 8: video description

Before publishing: replace planned chapter times with the edited ones, add the published Episode 6 and 7 links, and confirm the signed-out repo link. Make sure the copy matches what was observed on screen. See [recording checks](script.md#check-before-recording).

## Title

Azure VM Not Reporting? Five Checks Before You Reinstall AMA

## Description

```text
Your Azure VM is running, but the event you need isn't in Logs. Is the VM silent in that workspace, or is one stream missing?

Episode 8 builds on Episodes 6 and 7. We inspect the existing Windows and Linux workload VMs, their Azure Landing Zones monitoring setup, and the workload rule for Windows events and Linux syslog. The five checks cover the agent, identity, rules, network and the data the rule collects. The fault examples are illustrations, not outages created for the demo.

The checker reads Azure configuration without running commands on the VM. A provisioning status is not a health verdict, and a heartbeat doesn't prove your workload event arrived. The lab includes KQL to check both against the right VM and workspace.

CHAPTERS
0:00 The missing event
0:45 Two symptoms, different first checks
2:00 Agent and identity
3:40 Rules and destinations
5:00 Guest network path
6:15 What the rule collects
7:35 Verify the data you needed
8:40 Recap

FOLLOW ALONG
Read-only lab, checker, and KQL:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/08-silent-vm

Select the existing workload:
https://github.com/ThojoUno/az-mgmt-series/blob/HEAD/docs/platform-handoff.md#select-the-existing-workload

Use the existing workload from Episodes 6 and 7 in an approved test tenant. Episode 8 creates no resources; existing compute and logging costs still apply.

MICROSOFT DOCS
Troubleshoot AMA on Linux: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm
Troubleshoot AMA on Windows: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm
AMA network requirements: https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-network-configuration

#Azure #AzureMonitor #LogAnalytics
```
