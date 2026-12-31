# Known issues

**Observed** means it happened in a real run in December 2026 with accelerator v2.6.0 and bootstrap v7.3.4. **Source** means it was read in the code or docs but not triggered.

## Bootstrap

### `TF400948: A Git repository with the name ... already exists` (observed)
Azure DevOps creates an empty default repo named after each new project. The bootstrap's main repo defaults to `<service_name>-<environment_name>`. If the project has that name too, they clash.

Fix: change the project name, or set the repo name:
```yaml
resource_names:
  version_control_system_repository: "contoso-platform"
```
After a partial apply, keep the project name and change the repo name, so the existing project isn't replaced. Then plan again.

### `DisallowedProvider` for `Microsoft.CustomProviders` (observed)
Azure refused this registration on a credit-based partner benefit subscription. The cause isn't confirmed. The bootstrap has no top-level setting to skip a provider. Retrying doesn't help.

Fix: add `modules/azure/local_override.tf` in the downloaded bootstrap. Copy the current default list from `modules/azure/variables.tf` and leave out only the blocked provider:
```hcl
variable "resource_providers" {
  default = [ /* the module's list, without the blocked provider */ ]
}
```

### `No hosted parallelism has been purchased or granted` (observed)
The Azure DevOps organization has no Microsoft-hosted job for private projects. The files weren't tested, so don't treat this as a code failure.

Microsoft grants the free job automatically once billing is set up. The old request form is retired, although some pages still mention it. So if the job count stays at 0, check billing first:
1. In the right organization, open **Organization settings > Billing**. It should show a linked subscription, not a **Set up billing** button. Choosing a subscription isn't enough: it has to be saved.
2. The subscription must be in the same Entra tenant as the organization, and can't be a Free Trial.
3. The person needs to be a Project Collection Administrator, with Owner or Contributor on the subscription.
4. Check the count under **Organization settings > Parallel jobs**. Microsoft doesn't say how long the free job takes to appear.

Buying a job isn't the first answer.

A subscription with a spending limit was refused for billing (observed). Microsoft's docs exclude the Free Trial, and warn that Azure DevOps charges can reach a spending limit almost immediately and disable the subscription. Don't tell someone to remove a spending limit just for this, because it protects them from unexpected charges.

### `No agent found in pool Azure Pipelines` just after billing is set up (observed)
The free job can show as granted before Microsoft's hosted pool has an agent for the organization. A run started in that gap fails within seconds, and the files aren't tested. In one new setup, an agent appeared between 10 and 30 minutes after the job did. Microsoft doesn't state a delay.

Tell the user to expect a wait, so they don't start changing settings that are already right:
1. Confirm that the job count is 1 or more, and that the pipeline uses `vmImage: ubuntu-latest` or another current image.
2. Wait, then re-run the same check. Don't keep queuing runs.
3. If it still fails after an hour or so, try once more, then suggest Azure DevOps support.

If the job count is 0, see the previous issue instead.

### Subscription placed in two groups (observed in generated files)
With one subscription for management and connectivity, the generated files list it under both platform groups. Approving delivery could move it out of its landing zone. `move_subscriptions_to_target_management_group: false` doesn't change these files.

Fix: set `subscriptionsToPlaceInManagementGroup: []` in `platform-connectivity/main.bicepparam` and `platform-management/main.bicepparam`. Place it on purpose, in one group, last.

## Pipelines

### `Please provide a valid tenant or a valid subscription` (observed)
Sign-in worked, but the pipeline's identity couldn't see the subscription, because it wasn't under the new root management group. This happens when subscription moves were turned off in the bootstrap. Fix: move the subscription under that group, as described in [pipelines](pipeline.md). Extra role assignments aren't needed.

### `AuthorizationFailed` on a management group the run just created (observed)
One step was refused permission to write policies to its new group, then passed when the pipeline retried it. The likely cause is a delay before access reaches a new group. The task retries up to 10 times by itself, so don't cancel the run. If every retry fails, it's a real permission problem.

### The check passed, but nothing was previewed (observed)
On a first deployment, the pipeline skips the what-ifs and still shows them as passed. See [pipelines](pipeline.md).

### A what-if lists hundreds of modified policies (observed)
Usually noise on a repeat run. See "Reading a what-if on a live platform" in [pipelines](pipeline.md) before saying so.

## Cleanup

### `Remove-PlatformLandingZone` deletes far more than the landing zone (source)
The accelerator's docs suggest this command for cleanup. Its help says that, by default, it deletes **all resource groups** in the subscriptions it processes, not only the ones the accelerator created. It also resets Defender for Cloud plans to the Free tier. With one shared subscription, that includes every unrelated workload.

- In a dedicated, empty test setup it does its job. Use `-PlanMode` first and read the list.
- In any subscription with other resources, prefer deleting named items. List what the deployment created, check for locks and dependencies, and let the user run or approve each deletion.
- If they still want the command, they need `-ResourceGroupsToRetainNamePatterns` and `-SkipDefenderPlanReset`, and a reviewed plan.

A safe manual order: test resources, then move subscriptions out, then child management groups before parents, then logging resources, custom roles and leftover role assignments.

## Platform

### Saved queries fail in the workspace (observed)
The workspace module turns `forceCmkForQuery` on, and v2.6.0 has no setting for it. Saved queries then need a linked storage account. A basic log alert still worked.

Fix, if customer-managed storage isn't a requirement: in `templates/core/logging/main.bicep`, add a parameter and pass it to the workspace module beside `features`:
```bicep
param parLogAnalyticsWorkspaceForceCmkForQuery bool = false
// in the workspace module's params:
forceCmkForQuery: parLogAnalyticsWorkspaceForceCmkForQuery
```

### Policies to decide on
| Policy | Where | Why it needs a decision |
|---|---|---|
| `Deploy-MDFC-Config-H224`, `Deploy-SvcHealth-BuiltIn` | Root | Contain placeholder email addresses |
| `Enable-DDoS-VNET` | Landing zones, connectivity | Points at a DDoS plan that may not exist, and that plan is expensive |
| `Deploy-VM-Backup` | Landing zones | Backs up VMs automatically, which costs money and complicates cleanup |

Leave one out with `managementGroupExcludedPolicyAssignments`. Make the same change to `parManagementGroupExcludedPolicyAssignments` in the matching `main-rbac.bicepparam`, or role assignments may refer to a policy that isn't there.

### Defender for Endpoint policy fails on VMs (observed)
Azure said the subscription wasn't authorized to download the onboarding package. Defender for Servers was on the Free tier, which is the likely cause. Monitoring wasn't affected.

### A what-if shows tags being removed (observed)
An older tag policy had added tags the template doesn't include. The tags were present after deployment. A what-if doesn't show what policy will add afterwards.
