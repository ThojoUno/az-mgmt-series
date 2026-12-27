# From Empty to Governed: What Happens to a New VM in an Azure Landing Zone

**Length:** about 7 minutes
**Problem it solves:** new VMs go live with no monitoring, no patch schedule and no alerts, because someone has to remember to set them up.
**Promise:** by the end, you'll have seen one ordinary VM pick up all of that by itself, and you'll know which part of the platform did each job.
**Status:** draft. The code compiles but nothing here has been deployed. Everything marked 🔶 needs a real run. See [Check before recording](#check-before-recording).

Record this after episodes 3 to 11 are built. Publish it first.

## 0:00 Hook

> **Screen:** an email, full frame. The subject shows a fired heartbeat alert for `ep01-app`. 🔶

This server stopped reporting, and Azure emailed me about it.

Here's the interesting part. I never set up that alert. I didn't install a monitoring agent on this server, and I didn't add it to a patch schedule either.

All I did was create a VM. Let's rewind and watch what happened to it.

## 0:35 The usual way

> **Screen:** diagram. One VM on its own. Four empty boxes around it: guardrails, monitoring, patching, alerts.

Normally, a new VM is the start of a to-do list. Install the agent. Connect it to a rule. Pick a patch window. Create the alerts. Check nobody opened RDP to the internet.

Do that for one VM and it's fine. Do it for two hundred, across six teams, and some get missed. You find out which ones during an outage.

A landing zone turns that list around. You set the rules once, above the subscription, and every new VM inherits them.

> **Screen:** the same diagram. A management group appears above the VM, and lines run down to the four boxes.

## 1:20 Create the VM

> **Screen:** `lab/modules/demo.bicep`, the VM module. Highlight the comment, then the tag.

This is the whole VM. Windows Server, one disk, one network card. Look at what's missing: no agent, no patch settings, no alerts.

There's one line I do care about, this tag. `UpdateRing: dev`. That's how the VM says which patch group it belongs to. Remember it, because it matters later.

> **Screen:** run the deployment. Cut to finished. Then VM > Extensions, before policy has run. 🔶

It's running, and it's bare. Now we wait, because Azure Policy doesn't do this work instantly. By default it waits ten minutes after a resource is created.

While that timer runs, let's try to break something.

## 2:15 Guardrails: the platform says no

> **Screen:** `lab/blocked-rule.bicep`. Highlight source `Internet` and port `3389`. Deploy it. The red `RequestDisallowedByPolicy` error appears. 🔶

I'm going to open Remote Desktop to the whole internet. We've all seen someone do this "just for five minutes".

Denied. I'm an owner on this subscription, and it still said no.

The error names the policy that stopped me: management port access from the internet should be blocked. That policy isn't on my VM or my subscription. It's on a management group above them, so it covers every subscription underneath.

> **Screen:** the management group tree. Highlight Landing zones, then the demo subscription below it.

That's the first kind of policy: it stops things. The next kind builds things.

## 3:15 Monitoring: the agent turns up

> **Screen:** VM > Extensions, now showing `AzureMonitorWindowsAgent`. 🔶 Then the policy remediation or deployment that created it.

Same VM, a little later, and now it has the Azure Monitor Agent. I didn't install it. Policy saw a VM with no agent, and deployed one.

An agent alone does nothing, though. It needs a rule that tells it what to collect.

> **Screen:** the VM's data collection rule associations. Then the Heartbeat query from the lab guide. 🔶

Policy connected that too. Here's the VM checking in, in the same workspace as everything else we run.

One warning. The standard landing zone rules collect performance data, not Windows event logs. If you want those, episode 6 shows you how.

## 4:10 Patching: the tag pays off

> **Screen:** Azure Update Manager > Machines > `vm-ep01-app`. Show periodic assessment, then the associated schedule. 🔶

Next, updates. Azure now checks this VM for missing patches every 24 hours. That comes from the landing zone.

It also has a schedule: the dev ring, the day after Patch Tuesday. That part isn't in the standard landing zone. I added it, and it's in the repo.

The policy looked for that one tag and attached the matching schedule. No tag, no patching, so the tag is worth enforcing.

And patching doesn't use the monitoring agent at all. If one breaks, the other keeps working.

> **Screen:** Update Manager > History, a completed run on an older demo machine. On-screen label: "Earlier run". 🔶

Patch day is once a month, so this is a run from a machine that's been here longer.

## 5:10 Alerts: turn it off

> **Screen:** Monitor > Alerts > Alert rules. Filter to the heartbeat rule. Then stop the VM. 🔶

Last one. These alert rules come from Azure Monitor Baseline Alerts, a set of recommended alerts from Microsoft. Policy deployed these as well.

So I'll stop the VM and leave it.

> **Screen:** time jump, with the real elapsed time on screen. The alert fires, then the email from the opening shot. 🔶

By default, the rule looks for a machine that has been quiet for more than ten minutes, and it checks every five.

And there's the email from the start.

## 6:00 What did what

> **Screen:** the layer diagram from the thumbnail. Each layer lights up as it's named.

Let's put names on it.

**The landing zone** gave the VM a place to live, and rules to inherit.
**Policy** blocked the open port, and did the setup work.
**Monitoring** collects the data.
**Patching** follows the tag.
**Alerts** tell you when something goes wrong.

Two honest limits. This works for *new* machines. VMs you already have need a remediation task, and we'll do that. And it isn't free: agents, data and alerts all cost money, so we'll look at the bill too.

## 6:40 Wrap

If you do one thing today, open one of your own VMs and check four things. Is there an agent? Is there a data collection rule? Is there a patch schedule? Would anyone get an email if it stopped?

If any answer is no, this series fixes it. We start with an empty tenant. Next up: what you need before you run the accelerator.

---

## Title and thumbnail

- **Title:** What Happens to a New VM in an Azure Landing Zone
- **Alternative:** I Created One Azure VM. Policy Did the Rest.
- **Thumbnail:** the Data cloud episode 1 image, "From empty to governed"
- **Short:** the RDP rule being denied, as "Azure told the owner no"

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

- [ ] The extensions list is empty right after deployment
- [ ] `blocked-rule.bicep` is denied, and the error names the policy
- [ ] The agent and its rule association arrive without a manual remediation. Note how long each takes
- [ ] Heartbeat rows appear for `ep01-app`
- [ ] Periodic assessment is on, and the `dev` ring schedule is attached
- [ ] Stopping the VM **from the portal** fires the heartbeat alert. The published query doesn't check whether a VM was stopped on purpose, so it should
- [ ] The alert email arrives. Record the real elapsed time for the on-screen label
- [ ] A real patch run exists on another demo machine, for the history shot
- [ ] No subscription IDs, tenant names or email addresses are visible in any shot
- [ ] Recheck the ALZ and AMBA defaults in the week you record

## Sources

Checked December 27, 2026.

| Claim | Source |
|---|---|
| Policy waits 10 minutes by default after a create or update; existing resources need a remediation task | [deployIfNotExists effect](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/effect-deploy-if-not-exists) |
| RDP and SSH from the internet are denied at Landing zones | [Deny-MgmtPorts-Internet](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Deny-MgmtPorts-Internet.alz_policy_assignment.json) and the [landing zones archetype](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/archetype_definitions/landing_zones.alz_archetype_definition.json) |
| ALZ deploys the agent and rule association | [Deploy-VM-Monitoring](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Deploy-VM-Monitoring.alz_policy_assignment.json) |
| ALZ rules don't collect Windows events | Episode 6 research; recheck with that lab |
| Assessment every 24 hours comes from ALZ | [Enable-AUM-CheckUpdates](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Enable-AUM-CheckUpdates.alz_policy_assignment.json) |
| Patching doesn't need the Azure Monitor Agent | [Update Manager FAQ](https://learn.microsoft.com/en-us/azure/update-manager/update-manager-faq) |
| The ring attaches by tag | [aumAccelerator v2](../../accelerators/azure-update-manager/README.md) |
| Heartbeat alert: more than 10 minutes, checked every 5 | [AMBA heartbeat policy](https://github.com/Azure/azure-monitor-baseline-alerts/blob/main/services/Compute/virtualMachines/Deploy-VM-HeartBeat-Alert.json) |
