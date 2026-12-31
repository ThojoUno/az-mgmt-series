# Episode 0: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab, above all the $0 bill. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.

## Title

How Much of an Azure Landing Zone Can You Build for $0?

## Description

```text
Microsoft lists a full Azure landing zone at more than $5,600 a month before you run a single server. The same page lists one at $0.

In this video we build the free part: management groups, Azure Policy, a budget, an audit trail, alerts and a network. Then we make Azure refuse to create anything that isn't free, and find exactly where the bill starts.

You'll learn how to:
- Tell "always free" from "free for 12 months"
- Block resource types that cost money, with one built-in policy
- Find what that policy doesn't catch
- Keep Log Analytics inside the free 5 GB
- Get free alerts from the activity log

CHAPTERS
0:00 $5,638 or $0
0:45 Three kinds of free
1:45 The hierarchy
2:45 The $0 policy
3:45 Budget, logs, alerts, network
5:30 Azure says no
6:30 What it doesn't catch
7:45 Free monitoring
8:45 The bill
9:15 Where the bill starts
10:40 Wrap

TRY IT
Lab guide, Bicep and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/00-zero-dollar-landing-zone
Use an empty test subscription. The policy blocks changes to resources that aren't on the free list.

MICROSOFT DOCS
Free services: https://azure.microsoft.com/pricing/free-services
Landing zone scenarios and costs: https://azure.github.io/Azure-Landing-Zones/accelerator/starter-terraform/scenarios/
Management groups: https://learn.microsoft.com/azure/governance/management-groups/overview

Landing zone costs are Microsoft's estimates for West US, dated April 2, 2026.

#Azure #AzureLandingZone #AzurePolicy
```
