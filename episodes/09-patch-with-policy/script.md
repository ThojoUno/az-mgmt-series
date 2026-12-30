# Azure Update Manager: Patch Every VM with Azure Policy

**Length:** about 12 minutes
**Problem it solves:** servers get patched by hand, by whoever remembers, and new ones are missed.
**Promise:** by the end, a new VM with the right tag joins its patch ring without anyone touching it.
**Status:** draft. The code compiles but hasn't been validated against Azure or deployed. Everything marked 🔶 needs a real run. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** a plain calendar for July 2026. Circle Wednesday the 8th.

I wanted my test servers patched the day after Patch Tuesday. Patch Tuesday is the second Tuesday of the month. So I set the schedule to the second Wednesday. Makes sense, right?

> **Screen:** [diagram 1](media/01-july-2026.png).

Look at July 2026. The month starts on a Wednesday. So the second Wednesday is the 8th, and Patch Tuesday is the 14th.

My servers would have patched six days *before* the updates came out. And everything would have been green.

That bug was in my own accelerator. Let's fix it, and then get every VM patched without anyone having to remember.

## 0:50 How it fits together

> **Screen:** [diagram 2](media/02-three-parts.png).

There are three parts.

**Assessment** asks what's missing. **A schedule** says when to patch and what to install. Azure calls it a maintenance configuration. And **policy** decides which machines join.

This is Azure Update Manager. It doesn't need the Azure Monitor Agent or a Log Analytics workspace. For Azure VMs, it doesn't cost extra either.

> **Screen:** Policy > Assignments, with `Enable-AUM-CheckUpdates` highlighted. 🔶

If you deployed Azure landing zones, you already have the first part. This assignment checks every machine once a day.

But notice what it doesn't do. It tells you what's missing. **It doesn't install anything.** That's the gap we're filling.

## 2:00 Build the rings

> **Screen:** `lab/patching.bicepparam`, the dev and prod rings. Highlight each `recurEvery`.

A ring is a schedule plus a group of machines. Dev goes first, prod a week later. If an update breaks something, you find out in dev.

Here's the fix for the calendar bug. Don't say "second Wednesday". Say **second Tuesday, plus one day**. Now it can't come first, whatever day the month starts on.

And prod is the third Tuesday, plus one. That's always exactly seven days after dev.

> **Screen:** [diagram 3](media/03-time-zones.png).

One more catch, if you're in Asia or Australia. Microsoft releases updates at 10 in the morning, Pacific time. At midnight on Wednesday in Sydney, it's still Tuesday morning in Seattle. The updates aren't out yet. So use plus two days, or start later in the day.

> **Screen:** back to the file. Highlight `machineTags`.

Each ring picks its machines with a tag. Be careful here: **a ring with no tag takes every machine in the subscription.**

## 4:00 Look before you leap

> **Screen:** the deploy command, then `policyEnforcementMode = 'DoNotEnforce'`.

This can reboot servers, so I don't switch it on straight away. `DoNotEnforce` means policy looks, but doesn't touch.

> **Screen:** Policy > Compliance. The dev and demo rings, one non-compliant VM in each. 🔶

Now I can see who each ring would pick up. Non-compliant is good news here. It means "this machine would join".

But there's a trap. This setting stops policy acting *by itself*. **It doesn't stop a remediation task.** Start one now and it changes the machines anyway. So look, and don't press that button yet.

> **Screen:** deploy again with `policyEnforcementMode=Default`.

I'm happy with the list. Turn it on.

## 5:30 Machines you already have

> **Screen:** run the two remediation tasks, then Policy > Remediation. 🔶

Policy handles new machines by itself. For the ones you already have, you start a remediation task, one ring at a time.

> **Screen:** the VM's update settings, before and after. Patch orchestration is now Customer Managed Schedules. 🔶

It does two things. It attaches the schedule. And it changes the VM's patch mode, so Azure waits for that schedule. You need both.

## 6:30 A new machine

> **Screen:** `lab/new-vm.bicep`. Scroll to the tag. Then deploy it.

Now the promise. A brand new VM. There's nothing in this template about patching, apart from one tag.

> **Screen:** cut. The coverage query, with `vm-ep09-new` on the dev schedule. 🔶

And there it is, in the dev ring. Nobody touched it.

## 7:20 The one nobody tagged

> **Screen:** the same result. Highlight `vm-ep09-untagged`: NOT PATCHED, no schedule. 🔶

But look at this one. No tag, no ring, no patches. **And policy won't warn you.** The policy only looks at machines with the tag, so this one isn't on the list at all.

That's why I trust this query and not the compliance page. It starts from every VM and asks: is there a schedule, *and* is the patch mode right?

The policy only checks for the schedule. If somebody changes the patch mode later, it can still say compliant, while the VM isn't getting patched. 🔶

Run this every month. The file is in the repo.

## 8:40 Did it work?

> **Screen:** the first query in `queries/runs.kql`. `vm-ep09-win`, succeeded, with an installed count. 🔶

For the video, I made a ring that runs today. Here's the result: what was installed, what failed, and whether it rebooted.

Two rules about the window. It has to be between an hour and a half and just under four hours. And the VM has to be on, at least 15 minutes before it starts. If you shut dev down at night to save money, make sure it's awake for this.

## 9:40 Break it

> **Screen:** the command that damages the package list on `vm-ep09-app`. Then the failed assessment. 🔶

Now let's break one. I'm damaging the package list on this Linux VM, so it can't look for updates.

> **Screen:** cut. The alert email. Blur the address. 🔶

And here's the email. One machine failed, one alert.

My first version only sent it when *more than one* machine failed. Think about that. One broken server, no email.

## 10:50 The alert that would have caught everything

> **Screen:** the comment above `alertRules` in the accelerator's `subscription.bicep`.

One last mistake of mine. The old version connected its alerts to email with an alert processing rule, covering the whole subscription. That adds my patching email to **every** alert in the subscription.

Which is a problem, because later in this series we're adding a lot of alerts. Now each patching alert calls its own action group, and leaves the others alone.

## 11:20 Wrap

> **Screen:** diagram 1 again.

Count from Tuesday, not from Wednesday. Look before you enforce. And check for the machines nobody tagged.

The accelerator, the lab and the queries are in the repo. Try it in a test subscription first, because it does reboot things.

Next time, back to monitoring: the Azure Monitor Agent, and the one missing piece that leaves it installed, healthy and sending nothing.

---

## Title and thumbnail

- **Title:** Azure Update Manager: Patch Every VM with Azure Policy
- **Alternative:** Your Patch Schedule Might Run Before Patch Tuesday
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). "Patched six days early" above the July 2026 calendar
- **Short:** "The Patch Tuesday bug in my own accelerator", cut from the hook. The next month with this problem is September 2027

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

**Onboarding**

- [ ] Both deployments pass a what-if and succeed. The accelerator's module works when deployed directly to a subscription
- [ ] With `DoNotEnforce`, compliance shows `vm-ep09-win` and `vm-ep09-app` as non-compliant and leaves out `vm-ep09-untagged`
- [ ] Remediation attaches the schedule and changes the patch mode. Note how long it takes
- [ ] `vm-ep09-new` joins the dev ring by itself. Note how long it takes
- [ ] A VM that's attached to a schedule but has the wrong patch mode still shows as compliant. This comes from reading the policy definition. If you don't test it, cut the line at 7:20

**The patch run**

- [ ] The demo ring runs at its start time, and `vm-ep09-win` installs at least one update
- [ ] All three queries run and show what the script says. Check the `Status` and `Schedule` columns

**The alert**

- [ ] The damaged package list makes the assessment fail. `apt-get update` does fail with it, but how Update Manager reports that isn't tested. If the status isn't `Failed`, the alert won't fire
- [ ] The email arrives. The rules run every 6 hours, so start this the day before you record

**The rest**

- [ ] The outline also wants an Arc server. This lab doesn't have one, so don't say that Arc was tested
- [ ] No subscription IDs, tenant names or email addresses are visible in any shot, including the alert email
- [ ] Recheck the landing zone library and the pricing page in the week you record

## Sources

Checked December 30, 2026.

| Claim | Source |
|---|---|
| Patch Tuesday is the second Tuesday, typically at 10:00 AM Pacific | [Windows release cycle](https://learn.microsoft.com/en-us/windows/deployment/update/release-cycle) |
| Schedules can be offset from a weekday; the policy also sets Customer Managed Schedules | [Schedule recurring updates](https://learn.microsoft.com/en-us/azure/update-manager/scheduled-patching) |
| Window length, 15 minutes' notice, and VMs that are shut down | [Maintenance configurations](https://learn.microsoft.com/en-us/azure/virtual-machines/maintenance-configurations) |
| No Azure Monitor Agent or Log Analytics needed; free for Azure VMs, charged for some Arc servers | [Update Manager FAQ](https://learn.microsoft.com/en-us/azure/update-manager/update-manager-faq) |
| Assessment runs once every 24 hours | [Periodic assessment at scale](https://learn.microsoft.com/en-us/azure/update-manager/periodic-assessment-at-scale) |
| Landing zones assign `Enable-AUM-CheckUpdates` to the landing zones and platform groups | [Azure Landing Zones Library](https://github.com/Azure/Azure-Landing-Zones-Library/tree/main/platform/alz) |
| Remediation tasks still work with `DoNotEnforce` | [Policy assignment structure](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure#enforcement-mode) |
| The ring policy ignores machines without the tag, and only checks for the schedule | [Policy definition, version 3.16.0](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Azure%20Update%20Manager/AzUpdateMgmtCenter_ScheduledPatching_DINE.json) |
| Status values, and how long results are kept | [Query Update Manager logs](https://learn.microsoft.com/en-us/azure/update-manager/query-logs) |
| Alert processing rules can add action groups to a whole subscription | [Alert processing rules](https://learn.microsoft.com/en-us/azure/azure-monitor/alerts/alerts-processing-rules) |

The calendar and time zone claims were calculated for every month from 2026 to 2035. Second Wednesday comes before Patch Tuesday in 17 of those 120 months. Midnight on the day after is before the release in all 120 for Sydney, Auckland, Tokyo and Singapore.
