# Episode 10: video description

Before publishing:

- Replace the planned chapter times with the final edit's times.
- Confirm each portal shot against the [recording checklist](script.md#check-before-recording). Do not imply a run succeeded unless the recording shows it.
- Check the public repo links while signed out. This is Episode 10 in the 1–13 publication sequence. Link the Episode 9 video and, when live, Episode 11.

## Title

Azure Monitor Baseline Alerts: the alerts your landing zone was missing

## Description

```text
Episode 8 showed a VM that can go silent for days while everything still looks healthy. The landing zone was already collecting data. Nobody was watching.

In this episode we inventory what already alerts you, add one missing baseline coverage — the VM heartbeat alert — with Azure Monitor Baseline Alerts on the same landing zone, and prove one rule and one delivery without layering a second baseline.

You'll learn how to:
- Inventory existing alert rules, action groups and inherited assignments before changing anything
- Tell where AMBA puts things: metric alerts in the resource group, activity/health alerts and routing in a monitoring resource group
- Deploy the pinned AMBA-ALZ pattern from the landing-zone root management group, with validate and what-if first
- Prove the rule, the signal and the delivery separately — and label a delivery test honestly

AMBA ships as Azure Policy and defaults to enabling every service family. This episode turns on only what the demo needs, because alert rules are billed by signals and frequency.

CHAPTERS
0:00 The landing zone has a nervous system
0:50 What AMBA is and isn't
2:00 Inventory first
3:40 Pick one gap: the heartbeat
5:10 Deploy the upstream pattern
7:00 Prove the rule, the signal, and the delivery separately
8:40 Wrap

TRY IT
Lab guide and parameter file:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/10-amba-baseline
Platform handoff:
https://github.com/ThojoUno/az-mgmt-series/blob/HEAD/docs/platform-handoff.md
This deploys policy assignments across a management-group hierarchy and creates alert rules that cost money. Use only your approved test landing zone, and keep the deployment scope you previewed.

MICROSOFT DOCS
Azure Monitor Baseline Alerts: https://azure.github.io/azure-monitor-baseline-alerts/welcome
AMBA ALZ pattern deployment: https://azure.github.io/azure-monitor-baseline-alerts/patterns/alz/HowTo/deploy/Introduction-to-deploying-the-ALZ-Pattern/
Azure Monitor cost and usage: https://learn.microsoft.com/azure/azure-monitor/cost-usage
Azure Monitor pricing: https://azure.microsoft.com/en-us/pricing/details/monitor/

#Azure #AzureMonitor #Alerts
```