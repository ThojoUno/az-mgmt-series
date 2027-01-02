# Azure Update Manager: Schedule VM patching with Azure Policy

**Planned length:** about 9 minutes.

**Promise:** use the landing zone's existing assessment, opt the Episode 6 Windows VM into a patch ring and verify a real scheduled run without putting the untagged Linux VM on that schedule.

**Status:** offline checks only. Every portal result below is a shot to capture and confirm, not a result already observed. See [Check before recording](#check-before-recording) and the [platform handoff](../../docs/platform-handoff.md).

## 0:00 The calendar bug

> **Screen:** [July 2026 calendar](media/01-july-2026.png). Mark the 8th, then the 14th.

I wanted my test servers to patch the day after Patch Tuesday. Patch Tuesday is the second Tuesday of the month.[8] I picked the second Wednesday. Sounds right until you look at July 2026. The month starts on a Wednesday. The second Wednesday is the 8th. The second Tuesday is the 14th.

My schedule would have run six days **before** the updates came out. It was a bug in my own accelerator, and a green result wouldn't have told me I'd picked the wrong day.

## 0:50 What the landing zone already does

> **Screen:** [diagram](media/02-three-parts.png), then Policy > Assignments. Highlight the inherited `Enable-AUM-CheckUpdates` assignment. Open the latest assessment for the two Episode 6 VMs.

We already have Windows and Linux VMs from Episode 6. Episodes 4 and 5 left us with an inherited assessment assignment. It turns on the check for missing updates once every 24 hours; it doesn't install them.[2][16] Check the result as well as the time: a recent failed assessment isn't proof that scanning works.

The next bit is ours: a maintenance configuration says **when** to install and **what** it can install. A ring policy says **which** machines get that schedule.[1] Update Manager doesn't use the monitoring agent or the workspace we set up earlier.[9]

## 2:00 Build dev and prod

> **Screen:** `lab/main.bicep`. Highlight the two recurrences and show the schedule time zone.

Dev says `Month Second Tuesday Offset1`: count from Tuesday, then add a day. Prod says `Month Third Tuesday Offset1`: same local time, one week later. Use the offset, not the name of the following day.[1]

> **Screen:** [time-zone diagram](media/03-time-zones.png).

Check what that local time means before you ship it. Microsoft typically publishes the Windows monthly security update at ten in the morning Pacific.[8] Midnight Wednesday in Sydney is still Tuesday morning in Seattle. Move the time later, or use `Offset2` for both rings.

> **Screen:** open the two existing VMs' scheduled updates and the maintenance configurations' dynamic scopes. Leave both VMs untagged for the two previews.

First check whether another team already patches these VMs. A tag can also make a VM match someone else's dynamic scope. If there's a schedule already, settle who owns it before adding another.

Here, `PatchRing=ep09-dev` or `PatchRing=ep09-prod` is a deliberate opt-in. The policy can't reach outside the Episode 6 resource group, and it targets Azure VMs only.[4][15] I'm using Windows for dev and leaving prod empty. The Linux VM can keep scanning without getting this schedule.

## 3:40 Look before you enforce

> **Screen:** Stage 1 what-if: two schedules and two `DoNotEnforce` policies. After approved deployment, show the separate Stage 2 preview and the resulting grants at the workload resource group. Mask principal and scope IDs. Do not show untested steps as completed.

ARM can't predict a policy identity's principal ID before Azure creates it. That's why the first preview checks schedules and policy, and the second checks access using the actual identities.

> **Screen:** After verifying the grants and approval for the test window, opt in Windows with `PatchRing=ep09-dev` and leave Linux untagged. Use Policy > Compliance to show only the eligible Windows VM under dev, before enforcement.

What-if is for the resources I'm about to deploy. I use the compliance view to check which VMs match. Non-compliant for this policy means the machine is in scope and the required schedule link is missing, not that it needs an update.[15]

`DoNotEnforce` lets me check that list before policy can apply its effect on its own. It does **not** stop me from starting a remediation task. Don't run one while you're still reviewing.[4]

## 5:10 Attach the schedule

> **Screen:** show the Stage 1 enforcement preview with `Default`, then the approved dev remediation task. Cut to the VM's schedule and patch orchestration settings.

Once the scope looks right, I enable enforcement. Because the Windows VM already exists, I remediate the dev assignment. The built-in policy links the machine to `mc-ep09-dev` and sets patch orchestration to **Customer Managed Schedules**.[1][5][11] This can install updates and reboot the VM in the window. It's why I'm doing it on the disposable lab VM.

> **Screen:** `queries/coverage.kql`. Compare the schedule and orchestration on Windows with the untagged Linux VM. Compare `AssessmentMode` on both.

Check both columns: a link alone doesn't prove the right patch settings. And Linux can still have a fresh assessment with no link to either ring. That's precisely what I want in this demo.

## 7:00 Show the run, not just the schedule

> **Screen:** after the actual dev window, open Update Manager > History > By maintenance run ID. Find `mc-ep09-dev`, show the run ID and open the Windows VM's result. Compare with the assessment-only view. Show the corresponding `queries/runs.kql` output only if the Azure Resource Graph result is verified.

The assessment is a list of what was missing. The coverage query is the setup. Neither one tells me the window ran. Here's where I'd check: this exact schedule, this run ID, and the VM under it. Then I read the operation result: what installed, what failed and whether it rebooted.[3][6][18] If it installed zero patches, say zero. If the run is missing, check the scheduled time, membership, orchestration and whether the VM was on at least 15 minutes before the window.[7]

## 8:40 Wrap

> **Screen:** return to the July calendar, then show the lab guide and next-episode cards.

Count from Tuesday, check the targets before enabling policy, and use run history to find out what really happened. We've added scheduling; ALZ is still doing assessment. Episode 10 covers routing, and Episode 11 checks which alerts we actually have and tunes them. Patching history is not an alert, and don't assume the baseline alert stack covers every Update Manager signal.

## Title and thumbnail

- **Title:** Azure Update Manager: Schedule VM patching with Azure Policy
- **Alternative:** Your patch schedule might run before Patch Tuesday
- **Thumbnail:** [thumbnail.png](media/thumbnail.png), the July calendar with “Scheduled six days early” as the hook.
- **Short:** “The Patch Tuesday bug in my own accelerator,” cut from the hook.

## Check before recording

- [ ] Show the inherited ALZ assignment in the correct test subscription and confirm periodic assessment on both VMs. Verify no other schedule or dynamic scope would take the test VMs.
- [ ] Preview the two lab schedules and `DoNotEnforce` policy assignments first with both VMs untagged. After approved creation, preview the two resource-group grants separately with the real policy principal IDs. Verify both grants and expected compliance before enabling anything.
- [ ] Confirm dev remediation links only the Windows VM identified by `WIN_ID` to `mc-ep09-dev` in the selected `RG`, sets Customer Managed Schedules and leaves the Linux VM identified by `LINUX_ID` assessed without joining either ring.
- [ ] Capture a completed `mc-ep09-dev` maintenance run with the VM and per-VM installation result; quote the actual installed count and status. If no run exists, don't use explanatory footage as evidence of a successful run.
- [ ] Test all three Resource Graph queries with `WIN_ID` and `LINUX_ID` in the approved subscription, including matching the scheduled run ID to the installation result. Remove ARG footage if the portal is the only verified evidence.
- [ ] Hide tenant and subscription IDs, principal IDs and account details before publishing. Verify cleanup preserves the original Episode 6 VMs and ALZ assessment.

Microsoft Learn and the Microsoft policy sources below were checked December 31, 2026.

## Sources

[1] https://learn.microsoft.com/en-us/azure/update-manager/scheduled-patching
[2] https://learn.microsoft.com/en-us/azure/update-manager/periodic-assessment-at-scale
[3] https://learn.microsoft.com/en-us/azure/update-manager/query-logs
[4] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure
[5] https://learn.microsoft.com/en-us/azure/update-manager/manage-update-settings
[6] https://learn.microsoft.com/en-us/azure/update-manager/manage-multiple-machines
[7] https://learn.microsoft.com/en-us/azure/virtual-machines/maintenance-configurations
[8] https://learn.microsoft.com/en-us/windows/deployment/update/release-cycle
[9] https://learn.microsoft.com/en-us/azure/update-manager/update-manager-faq
[11] https://learn.microsoft.com/en-us/azure/governance/policy/how-to/remediate-resources
[15] https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Azure%20Update%20Manager/AzUpdateMgmtCenter_ScheduledPatching_DINE.json
[16] https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Enable-AUM-CheckUpdates.alz_policy_assignment.json
[18] https://learn.microsoft.com/en-us/azure/update-manager/sample-query-logs
