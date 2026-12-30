# Azure Update Manager accelerator (v2)

Deploys governed patching to landing zone subscriptions:

- **Patch rings:** maintenance configurations for Windows and Linux, timed from Patch Tuesday
- **Onboarding:** a policy per ring that attaches Azure VMs and Arc servers and sets the VM patch mode
- **Alerts:** email when an assessment or installation fails, even on one machine

Azure Update Manager does not need the Azure Monitor Agent or a Log Analytics workspace.

## Before you start

- An Azure landing zone, or any management group hierarchy
- Owner on the management group, because the deployment creates policy assignments and role assignments
- `Microsoft.Maintenance`, `Microsoft.Insights`, `Microsoft.ManagedIdentity` and `Microsoft.PolicyInsights` registered in each subscription
- Azure CLI and Bicep. PowerShell 7 and Pester 5 to run the tests

**Periodic assessment:** the ALZ policy library already assigns `Enable-AUM-CheckUpdates`. Set `assignPeriodicAssessment = true` only if your hierarchy doesn't have it.

## Deploy

1. Copy `main.sample.bicepparam` to `main.local.bicepparam` and add your subscriptions. Git ignores the copy. Set each `startDateTime` at least 15 minutes ahead.
2. Preview the deployment:

   ```bash
   az deployment mg what-if --management-group-id <mg-id> --location <region> --parameters main.local.bicepparam
   ```

3. Deploy with `policyEnforcementMode = 'DoNotEnforce'` and review policy compliance to see which machines each ring would pick up:

   ```bash
   az deployment mg create --management-group-id <mg-id> --location <region> --parameters main.local.bicepparam
   ```

4. Change it to `'Default'` and deploy again. New machines now join their ring automatically.
5. Onboard existing machines, one ring at a time:

   ```bash
   pwsh ./scripts/Start-UpdateRemediation.ps1 -SubscriptionId <id> -AssignmentName aum-ring-dev
   ```

> **Remediated machines can reboot in their next window** unless the ring uses `rebootSetting: 'Never'`.

## Patch ring timing

| Ring | `recurEvery` | Runs |
|---|---|---|
| dev | `Month Second Tuesday Offset1` | Day after Patch Tuesday |
| prod | `Month Third Tuesday Offset1` | Exactly 7 days after dev |

Avoid `Month Second Wednesday`. In a month that starts on a Wednesday, such as July 2026, it runs six days *before* Patch Tuesday, so dev misses that month's updates.

**East of about UTC+6, midnight with `Offset1` is too early.** Microsoft typically releases updates at 10:00 AM Pacific on Patch Tuesday. When it's midnight on Wednesday in Singapore, Tokyo or Sydney, they aren't out yet. Use `Offset2` for both rings, which keeps them seven days apart, or start later in the day.

To run several rings in one subscription, give each ring `machineTags`. A machine without a matching tag is not patched, and a ring without tags takes every machine.

## What changed from v1

| v1 | v2 |
|---|---|
| ALZ-Bicep classic and copied CARML modules | Azure Verified Modules from the public registry |
| Second Wednesday schedule | Offset from Patch Tuesday |
| Alert when more than one machine fails | Alert when one machine fails |
| Alert processing rule covering the whole subscription | Rules call the action group directly, so AMBA alerts are unaffected |
| `duration` ignored | `duration` applied |
| Start date reset on each deployment | Fixed start date |
| Windows only, no Arc assessment policy | Windows and Linux, Azure VMs and Arc |
| Log Analytics Reader for the alert identity | Reader |
| Pending updates alert always on | Optional, because it fires every month by design |

## Limits

- Scheduled guest patching windows must be 01:30 to 03:55 long and at least 6 hours apart.
- Windows 10 and 11 are not supported by Update Manager. Use Intune.
- Update Manager charges for some Arc-enabled servers. Check the pricing page before onboarding them.
- Pre and post events and scale sets are not included yet.

## Test

```bash
pwsh -Command "Invoke-Pester -Path tests -Output Detailed"
```

The tests compile the templates and check schedule dates and settings. They don't contact Azure.
