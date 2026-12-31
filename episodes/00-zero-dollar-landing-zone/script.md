# How Much of an Azure Landing Zone Can You Build for $0?

**Length:** about 11 minutes
**Problem it solves:** people put off governance because they think it's expensive, or get a surprise bill from a "free" lab.
**Promise:** by the end, you have a governed and monitored subscription that costs nothing, and you know what starts the bill.
**Status:** draft. The code compiles but hasn't been validated against Azure or deployed. Everything marked 🔶 needs a real run. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** Microsoft's landing zone scenarios page, with the monthly cost column. Highlight 5,638.36.

This is what Microsoft says a full Azure landing zone costs. Five thousand, six hundred dollars a month. That's one region, with Azure Firewall, before you run a single server.

> **Screen:** scroll to "Management Only". Highlight 0.00.

And this is on the same page. Zero.

Same management groups. The same kind of policies. So how much of a landing zone is actually free? Let's build it, make Azure *refuse* to spend money, and then find exactly where the bill starts.

## 0:45 Three kinds of free

> **Screen:** diagram 1: three boxes, "Always free", "Free up to a limit", "Free for 12 months". *(to draw)*

First, "free" means three different things in Azure.

Some things are **always free**. Management groups. Azure Policy on Azure resources. Cost Management. Virtual networks.

Some are **free up to a limit**. The big one is logs: five gigabytes a month.

And some are free for **twelve months**, for new customers only. That's where the free VM lives. If your company already uses Azure, you don't get that one.

Today I only use the first two. So this works in a tenant that's ten years old.

## 1:45 The hierarchy

> **Screen:** `lab/platform.bicep`, the management group modules. Then deploy it.

Start at the top. Three management groups: one parent, one for the platform, one for landing zones. Whatever I set on the parent reaches everything below it.

> **Screen:** the portal, Management groups. Move the subscription into `mg-zero-landingzones`. 🔶

Then I move an empty subscription in. From now on it follows the rules, and the person who owns that subscription can't switch them off.

## 2:45 The $0 policy

> **Screen:** `freeResourceTypes` in the same file.

Here's my favorite part. This is a built-in policy called "Allowed resource types". Mostly you see it used for compliance. I'm using it as a spending limit.

This list only has types with no fixed charge. A network is on it. A public IP address isn't. A firewall isn't. A virtual machine isn't.

> **Screen:** highlight `policyEffect string = 'Audit'`.

It starts on Audit. It tells me what *would* be blocked. That matters, because Deny doesn't only stop new things. It also stops changes to the things you already have. So look first.

## 3:45 Fill the subscription

> **Screen:** `lab/main.bicep`. Scroll slowly, then deploy it.

Now the subscription. Four things.

**A budget** of one dollar, with an email at one percent. That's the first cent.

**The activity log**, sent to a workspace. That's the record of who changed what. Azure doesn't charge to bring it in, and it keeps it for ninety days.

**Alerts.** Activity log alerts are free, up to a hundred rules. I'm making two. One tells me when Azure itself has a problem. The other tells me when somebody touches a firewall rule on my network.

**And a network**, with a security group on it. No way out to the internet yet. Remember that, because it comes back.

> **Screen:** `modules/lab.bicep`. Highlight `dailyQuotaGb: '0.16'`.

One number to notice. The workspace stops at 0.16 gigabytes a day. Times thirty-one days, that's just under the five free ones.

And here's the catch people miss. **That five gigabytes isn't per workspace. It's for your whole billing account.** Ten workspaces share one allowance.

## 5:30 Turn on the block

> **Screen:** the Resource Graph query, with no results. Then deploy with `policyEffect=Deny`. 🔶

Nothing here is off the list, so I turn on Deny. Give it five minutes.

> **Screen:** the public IP command, and the red `RequestDisallowedByPolicy` error with our message. 🔶

Now I'll try to create one public IP address. It's only a few dollars a month.

Blocked. "This resource type is not on the $0 list." Azure just refused to take my money.

## 6:30 What it doesn't catch

> **Screen:** the policy definition. Highlight `"mode": "Indexed"`.

But don't trust this too much. I read the definition, and there are two holes.

One. It only checks resource types that have tags and a location. A paid Defender for Cloud plan is a *setting* on the subscription. It has neither. So somebody can still turn that on, and it does cost money. 🔶

Two. It checks *types*, not usage. My workspace is allowed. If something sends it fifty gigabytes, that isn't free.

> **Screen:** the budget, then the daily cap.

That's why the cap and the budget are there too. And know what those do. The cap can overshoot, and you pay for the extra. **The budget doesn't stop anything.** It sends an email, and the cost data behind it can be a day old.

Three nets. None of them is perfect by itself.

## 7:45 Is it really monitored?

> **Screen:** the command that adds a security rule. Cut. The alert email. Blur the address. 🔶

Let's use the free monitoring. I'll add a rule to the network. And there's the email: what changed, and who did it.

> **Screen:** query 2 in `queries/logs.kql`: the blocked public IP address. 🔶

And in the logs, there's my blocked attempt from earlier.

> **Screen:** query 1. `AzureActivity`, `IsBillable` false. 🔶

Now the proof. This is every kind of data in the workspace. Billable: false.

## 8:45 The bill

> **Screen:** cut. "Two days later". Cost analysis, grouped by resource. 🔶

Two days later. Here's the bill.

Zero. Management groups, policy, a budget, an audit trail, alerts and a network.

## 9:15 Where the bill starts

> **Screen:** diagram 2: the $0 landing zone on the left, a VM on the right, a price tag on each part it needs. *(to draw)*

So what does it take to break that? One VM. And it isn't only the VM.

There's the time it runs. There's its **disk**, which you pay for even when the VM is off. And it needs a **way out to the internet**. That's the missing piece from earlier. New networks don't get one by default any more, so you add a public IP address or a NAT gateway. Those are billed by the hour.

Then it starts sending logs, and *those* count toward the five gigabytes.

What about looking after it? Patching an Azure VM with Update Manager is free. Policy is free. Governance was never the expensive part.

> **Screen:** the scenario cost table for one region with Azure Firewall. Highlight DDoS Protection Plan 2,944.00, then Azure Firewall 1,277.50.

And that five thousand, six hundred? More than half is one line: the DDoS protection plan. Next is the firewall. **It's nearly all network.** You might need it. But decide that, line by line. Don't let it stop you from starting.

## 10:40 Wrap

> **Screen:** diagram 1 again.

Management groups, policy, a budget, the activity log and alerts. If you have an Azure subscription and you don't have these, cost isn't the reason.

The code is in the repo, with the cleanup steps. Use an empty subscription.

This is the small version. In the rest of the series we build the real one, starting with what it looks like when it's finished.

---

## Title and thumbnail

- **Title:** How Much of an Azure Landing Zone Can You Build for $0?
- **Alternative:** I Made Azure Refuse to Charge Me
- **Thumbnail:** "$5,638" crossed out next to "$0". *(to draw, Graphite on Data cloud)*
- **Short:** the blocked public IP address, cut from 5:30

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

**The build**

- [ ] Both deployments pass a what-if and succeed, the first one also when the management groups don't exist yet
- [ ] The lab still deploys with the policy on `Deny`. If something is blocked, add it to the list or drop it
- [ ] The budget accepts an amount of 1

**The block**

- [ ] The public IP address fails with `RequestDisallowedByPolicy`, and the error shows our message
- [ ] A Defender for Cloud plan isn't blocked. This comes from reading the policy definition. A plan can bill, so check its trial first. If you don't test it, say "as far as I can tell from the definition"

**Monitoring**

- [ ] The email arrives after the security rule is added. Note how long it takes
- [ ] The blocked attempt shows in query 2. The operation name isn't tested
- [ ] `AzureActivity` shows as not billable in query 1. If the table isn't listed, use the workspace's **Usage and estimated costs** page

**The bill**

- [ ] Cost analysis shows zero after at least two full days, and no budget email arrives. **Don't record 8:45 until this is true**
- [ ] No other workspace in the billing account has used up the free 5 GB

**In the week you record**

- [ ] Recheck every price and limit. The landing zone costs on screen are for West US, dated April 2, 2026
- [ ] The pricing pages were read from copies saved in October 2026. Open them live
- [ ] No tenant names, subscription IDs or email addresses are visible in any shot

## Sources

Checked December 30, 2026. Pages marked † are Azure pricing pages, read from copies saved October 26 and 27, 2026.

| Claim | Source |
|---|---|
| Monthly fixed costs: 5,638.36 for one region with hub, spoke and Azure Firewall; 0.00 for management only. West US, April 2, 2026. Usage isn't included | [Scenarios](https://azure.github.io/Azure-Landing-Zones/accelerator/starter-terraform/scenarios/) |
| DDoS Protection Plan 2,944.00, Azure Firewall Premium 1,277.50, public IP addresses 14.60 for four | [One region, hub and spoke, Azure Firewall](https://azure.github.io/Azure-Landing-Zones/accelerator/starter-terraform/scenarios/single-region-hub-and-spoke-vnet-with-azure-firewall/) |
| Always free and 12-month services; the 12 months are for new customers only | [Free services](https://azure.microsoft.com/en-us/pricing/free-services) † |
| Management groups have no extra cost | [Management groups announcement](https://azure.microsoft.com/en-us/blog/azure-management-groups-now-in-general-availability/) |
| Subscription owners can't change inherited policy; the root group needs elevated access | [Management groups overview](https://learn.microsoft.com/en-us/azure/governance/management-groups/overview) |
| Policy is free for Azure resources; machine configuration costs extra for Arc servers | [Policy pricing](https://azure.microsoft.com/en-us/pricing/details/azure-policy/) † |
| Allowed resource types: `Indexed` mode, with Audit or Deny | [Policy definition, version 1.1.0](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/General/AllowedResourceTypes_Deny.json) |
| `Indexed` only checks types with tags and a location | [Definition structure](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/definition-structure-basics) |
| An assignment takes about five minutes to apply | [Get compliance data](https://learn.microsoft.com/en-us/azure/governance/policy/how-to/get-compliance-data) |
| First 5 GB a month free per billing account; 100 activity log alert rules per subscription; 1,000 emails a month | [Azure Monitor pricing](https://azure.microsoft.com/en-us/pricing/details/monitor/) † |
| No ingestion charge for the activity log, and 90 days of retention | [Activity log](https://learn.microsoft.com/en-us/azure/azure-monitor/fundamentals/activity-log) |
| The daily cap can overshoot, and the extra is billed | [Daily cap](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/daily-cap) |
| Cost Management is free for Azure | [Cost Management pricing](https://azure.microsoft.com/en-us/pricing/details/cost-management/) † |
| Budgets don't stop resources; cost data takes 8 to 24 hours; new subscriptions can wait 48 hours | [Create budgets](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/tutorial-acm-create-budgets) |
| Virtual networks are free; peering is charged at both ends | [Virtual Network pricing](https://azure.microsoft.com/en-us/pricing/details/virtual-network/) † |
| New networks have no default way out, with recent API versions and in the portal | [Default outbound access](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access) |
| Update Manager is free for Azure VMs, and charged for some Arc servers | [Update Manager pricing](https://azure.microsoft.com/en-us/pricing/details/azure-update-management-center/) † |
| Defender for Cloud: the foundational plan is free, others are charged per resource | [Defender for Cloud pricing](https://azure.microsoft.com/en-us/pricing/details/defender-for-cloud/) † |
| Deny also stops updates to resources that match | [Deny effect](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/effect-deny) |
| Disks are still charged while a VM is deallocated | [VM states and billing](https://learn.microsoft.com/en-us/azure/virtual-machines/states-billing) |
