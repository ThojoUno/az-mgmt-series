# Pipelines: first deployment and later changes

Findings from one Azure DevOps setup in December 2026, with accelerator v2.6.0 and bootstrap v7.3.4. GitHub wasn't tested. Timings are examples, not limits.

## Before the first run

**The pipelines can only see subscriptions under the new root management group.** Their identities get access there and inherit it downward. By default the bootstrap moves the platform subscriptions under that group. If moves were turned off, someone has to do it by hand before the check can pass (this changes Azure, so ask first):

```bash
az account management-group subscription add --name <root management group> --subscription <subscription-id>
```

Its resources then come under the root policies when they're deployed. Don't work around this by giving the pipeline extra roles.

## What to expect

| | First deployment | Later changes |
|---|---|---|
| What-ifs | **Skipped, but shown as passed** | Run for every step |
| What is deployed | All steps | All steps again, even for a one-line change |
| Time in one setup | 60 minutes | 54 minutes, after about 12 minutes of what-ifs |

- The pipeline treats a run as the first deployment while the root group has no child management groups. Preview from a local what-if instead, and say that the green check isn't a preview.
- A merge to `main` starts delivery. The deploy stage then waits for approval on the apply service connection. Confirm that the approval exists before merging, and leave approving to the user.
- Compare the merged files with the previewed ones before anyone approves.

## Reading a what-if on a live platform

Unchanged policies can show as modified. In one repeat run, the root step reported 207 to modify and 18 unchanged, with nothing really different. Azure fills in fields the template doesn't set, such as `version`, and the what-if can't resolve some template expressions.

So don't report the raw count as the impact, and don't dismiss everything as noise either:
1. Look at creates and deletes first. They should match the pull request.
2. Look at steps the pull request changes, and at real resources such as the workspace.
3. For the rest, sample the modified properties and confirm that they're fields Azure fills in or unresolved expressions.
4. List what the what-if couldn't evaluate, such as role assignments.

A modified role assignment that belongs to another hierarchy isn't noise. It means two landing zones are sharing a subscription or identity.

## Placing a subscription through code

Set the list in the target group's parameter file, for example `landingzones-online/main.bicepparam`, and open a pull request:

```bicep
subscriptionsToPlaceInManagementGroup: ['<subscription-id>']
```

The what-if should show one create, for the placement. Do this after the first deployment, so logging exists before the landing zone policies apply. Leave the bootstrap's own move setting as it was, because turning it on later could pull the subscription back to the root group (expected, not tested).

## Removing things from the templates

Delivery uses deployment stacks set to delete whatever the templates no longer contain. Treat a removed line as a deletion, and check what it covers. What happens to a subscription when its placement line is removed wasn't tested.
