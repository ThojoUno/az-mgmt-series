# Episode 9: video description

Before publishing:

- Replace the planned chapter times with the final edit's times.
- Confirm each portal shot against the [recording checklist](script.md#check-before-recording). Do not imply a run succeeded unless the recording shows it.
- Check the public repo links while signed out. This is Episode 9 in the 1–13 publication sequence. Link the Episode 8 video and, when live, Episode 10.

## Title

Azure Update Manager: Schedule VM patching with Azure Policy

## Description

```text
“Second Wednesday” sounds like the day after Patch Tuesday. In July 2026 it was six days before. That bug was in my own patching accelerator.

In this episode we fix the calendar, keep the daily assessment inherited from Azure Landing Zones, and add opt-in dev and prod maintenance schedules. We reuse the Windows and Linux VMs from Episode 6 and keep the untagged VM out of the patch rings.

You'll learn how to:
- Set dev for the day after Patch Tuesday and prod a week later
- Check existing schedules, then preview which machines the policy will pick up
- Remediate an existing VM and verify its schedule and patch settings
- Tell the difference between an assessment, a schedule assignment and a completed installation run

Only scheduling is deployed here. Routing and alerts are covered in Episodes 10 and 11.

CHAPTERS
0:00 The calendar bug
0:50 What the landing zone already does
2:00 Build dev and prod
3:40 Look before you enforce
5:10 Attach the schedule
7:00 Show the run, not just the schedule
8:40 Wrap

TRY IT
Lab guide, Bicep and queries:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/09-patch-with-policy
Platform handoff:
https://github.com/ThojoUno/az-mgmt-series/blob/HEAD/docs/platform-handoff.md
This can patch and reboot a machine. Use only your disposable Episode 6 VMs in the approved test landing zone.

MICROSOFT DOCS
Schedule recurring updates: https://learn.microsoft.com/azure/update-manager/scheduled-patching
Update deployment history: https://learn.microsoft.com/azure/update-manager/manage-multiple-machines#update-deployment-history-by-maintenance-run-id
Query Update Manager logs: https://learn.microsoft.com/azure/update-manager/query-logs

#Azure #AzureUpdateManager #PatchTuesday
```
