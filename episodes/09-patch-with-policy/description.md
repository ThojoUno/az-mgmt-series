# Episode 9: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.
- Release order: this is the second video. Add a link to the episode 8 video.

## Title

Azure Update Manager: Patch Every VM with Azure Policy

## Description

```text
"Second Wednesday" sounds like the day after Patch Tuesday. In July 2026 it was six days before. That bug was in my own patching accelerator.

In this video we fix it, then use Azure Update Manager and Azure Policy to patch VMs in rings: dev first, prod a week later. New VMs with the right tag join by themselves.

You'll learn how to:
- Build a schedule that always follows Patch Tuesday, in your time zone
- Preview which machines a patch policy would pick up
- Onboard the VMs you already have
- Find the VMs that nobody tagged, because policy won't tell you
- Get an email when even one machine fails

CHAPTERS
0:00 Patched six days early
0:50 Assessment, schedule, policy
2:00 Build the rings
4:00 Look before you enforce
5:30 VMs you already have
6:30 A new VM joins by itself
7:20 The VM nobody tagged
8:40 Did the patch run work?
9:40 Break it and get the alert
10:50 The alert that caught everything
11:20 Wrap

TRY IT
Lab guide, Bicep and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/09-patch-with-policy
The Azure Update Manager accelerator:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/accelerators/azure-update-manager
This patches and can reboot servers. Use a test subscription. The lab costs money while it runs, so delete it the same day.

MICROSOFT DOCS
Schedule recurring updates: https://learn.microsoft.com/azure/update-manager/scheduled-patching
Maintenance configurations: https://learn.microsoft.com/azure/virtual-machines/maintenance-configurations
Query Update Manager logs: https://learn.microsoft.com/azure/update-manager/query-logs

#Azure #AzureUpdateManager #PatchTuesday
```
