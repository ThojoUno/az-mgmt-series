# Episode 7: Associate the Episode 6 DCR with Azure Policy

[Script](script.md) · [Bicep](lab/policy.bicep) · [Coverage query](queries/coverage.kql) · [Payload queries](queries/demo.kql) · [Platform handoff](../../docs/platform-handoff.md)

**Status:** the revised templates and policy wiring were checked offline. Azure assignment, RBAC, remediation, policy evaluation, and log ingestion have not been exercised on this path. The results below are expected, not recorded timings.

## 1. Verify what Episode 6 left behind

Use the same test subscription under **Landing Zones > Online**, the existing ALZ shared workspace, and **`rg-ep06-ama-dcr`** with **`vm-ep06-win`** and **`vm-ep06-linux`** running. Both VMs should already have AMA, the baseline identity and rule associations, and a recent heartbeat from inherited `Deploy-VM-Monitoring`. If not, investigate the inherited assignment with the platform owner before continuing. Nothing here installs AMA, assigns its identity, or deploys the ALZ initiative again.

If Episode 6 skipped the extra rule because the signals were already covered, use the existing coverage as the walkthrough and do not deploy this lab. Otherwise open **Monitor > Data Collection Rules > `dcr-ep06-events` > Resources**. Verify this is the original rule in `rg-ep06-events-rule`, in the same subscription as the VMs and using the shared workspace. Record its full resource ID privately. Expect Linux to have one association to it (`dcra-ep06-events`) and Windows to have none. Other rule associations don't count. In Azure Resource Graph Explorer, [query by exact DCR ID](queries/coverage.kql), restricting the Explorer scope to this test subscription.

If Windows already has a policy-created association, you're past the before shot; verify the current state and use fresh log proof instead. If you used the older draft and manually linked Windows, remove **only** its manual `dcra-ep06-events` link to this exact DCR if you're approved to reset the shot and no enabled association policy would immediately replace it. Leave Linux and every ALZ link untouched.

## 2. Assign the two association-only policies

From this directory, confirm the active CLI tenant and subscription match the handoff. The **human deployer** needs ARM deployment permissions in both `rg-ep06-ama-dcr` and `rg-ep06-events-rule` (the Reader grants use a nested deployment in the latter). They also need policy-assignment and RBAC grant permissions at the workload RG and RBAC grant permission on the exact DCR. These are the deployer's requirements, not the policy identities' runtime permissions below. If either RG's owner can't approve the deployment, stop; don't grant subscription-wide access.

Repeat [Episode 6's coverage inventory](../06-ama-dcr/README.md#1-check-coverage-before-adding-a-rule) for the workload RG before assigning or remediating the policies. Check all effective rules and collectors, XPath/syslog filters, transforms, and destinations, not just links to `dcr-ep06-events`. Reuse existing equivalent coverage and stop if coverage is partial, overlapping or unknown. If Episode 6 skipped the extra rule because the signals were already covered, use the existing coverage as the walkthrough and don't deploy this lab. A policy that checks only one exact DCR ID may report noncompliance even when another rule already covers the signal.

In **Policy > Assignments**, look for policies already effective at this scope and targeting the same DCR. Reuse an existing applicable assignment instead of deploying a duplicate. For a fresh deployment, both Episode 7 assignments should be absent. If you already deployed these exact Episode 7 assignments, follow the grant migration below before updating them in place. In either case, no in-scope VM should collect the same payload twice. Recheck this for new VMs before switching to `Default`.

| Assignment | Built-in definition | Target |
|---|---|---|
| `ep07-windows-events` | [Configure Windows Machines to be associated with a Data Collection Rule or a Data Collection Endpoint](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Monitoring/AzureMonitor_DCRA_Windows_DINE.json) | Existing `dcr-ep06-events` |
| `ep07-linux-syslog` | [Configure Linux Machines to be associated with a Data Collection Rule or a Data Collection Endpoint](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Monitoring/AzureMonitor_DCRA_Linux_DINE.json) | Same DCR ID |

The [built-ins](https://learn.microsoft.com/en-us/azure/virtual-machines/policy-reference) create associations only. The assignments target `rg-ep06-ama-dcr` and select `Microsoft.Compute/virtualMachines` (not Arc or VM scale sets). Each assignment gets a **system-assigned policy identity**; neither identity is put on a VM. The template gives them **Monitoring Contributor on this workload RG only** (association write and deployment permissions) and **Reader on the exact Ep6 DCR** (not on the DCR RG or the workspace). The built-ins list Monitoring Contributor and Log Analytics Contributor; this lab selects Monitoring Contributor for the association and ARM deployment operations it already covers, without granting workspace permissions. This narrower RBAC path is based on the [published actions](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/monitor), not yet a live remediation result.

**Approved custom or gallery images.** Keep `scopeToSupportedImages: true`. The built-in AMA-supported image filters still apply; both additional image lists are empty by default. To add an approved image that runs a supported OS and already has AMA coverage, set `listOfWindowsImageIdToInclude` or `listOfLinuxImageIdToInclude` in a local copy of `lab/policy.bicepparam` beside `lab/policy.bicep`, and use that copy for both deployment commands. Put each ID only in the list for its OS; the exception is an image-ID match, not an AMA support or agent check.

Both definitions check `Microsoft.Compute/imageId` with an `in` comparison. Copy the VM's full `storageProfile.imageReference.id` (for example, read it with `az vm show -g rg-ep06-ama-dcr -n <vm-name> --query storageProfile.imageReference.id -o tsv`). A managed image ID looks like `/subscriptions/<subscription-id>/resourceGroups/<image-rg>/providers/Microsoft.Compute/images/<image>`. A gallery ID ends in `/galleries/<gallery>/images/<definition>` or `/galleries/<gallery>/images/<definition>/versions/<version>` under the same ARM provider path. Use exactly the form the VM reports, including `/versions/<version>` if present. A definition ID does not match a version ID. Don't use wildcards, Marketplace URNs, or other image reference fields. If `imageReference.id` is absent, this exception cannot match. Check that each approved VM appears under the intended assignment after evaluation; an unlisted image outside the built-in filters can be **Not applicable**, not compliant.

**One-time RBAC migration from the older draft.** Grant names now use the scope ID, role definition ID, and principal ID. If the earlier draft ran, inventory its grants at the workload RG and the exact DCR *before* deploying this version. A legacy grant for the current principal still occupies the same scope/role/principal tuple, so the new GUID can fail with `RoleAssignmentExists`. The deployment does not delete legacy grants.

1. Record the current Episode 7 assignment principal IDs (and prior IDs if the policies were recreated). Confirm each legacy grant's full resource ID and ownership using the previous deployment records or its old name: `guid(workloadRgId, policyAssignmentName, 'Monitoring Contributor')` on `rg-ep06-ama-dcr`, and `guid(dcrId, policyAssignmentName, 'Reader')` on `dcr-ep06-events`. The assignment names are in the table above. Verify the exact scope, role, and Episode 7 principal; don't assume an unfamiliar or deleted principal belongs to the lab.
2. In an approved maintenance window with no Episode 7 remediation running, remove only those confirmed legacy grants by their full role-assignment resource IDs. Keep the policy assignments and their identities if still present. Leave unrelated or inherited grants, all associations, and ALZ/AMBA untouched. If you can't confirm a grant's ownership or can't get approval for the brief permissions gap, stop and ask the scope owner.
3. Preview and redeploy with `DoNotEnforce`, then verify both current principals have their intended grants at the two exact scopes before starting remediation. If an older principal was replaced, its grant does not collide with the new principal's tuple, but remove it if confirmed as obsolete Episode 7 access.

```bash
az deployment group what-if --name ep07-associations -g rg-ep06-ama-dcr \
  --parameters lab/policy.bicepparam
```

Check that the preview includes only the two assignments, their identities and the scoped grants (plus module deployment records). If approved, run `create` in place of `what-if`. Default parameters use `DoNotEnforce`: policy evaluates, but won't attach a rule on create/update automatically. Explicit remediation still works. Don't use an initiative, add an agent, or grant more roles to work around a failed deployment.

## 3. Remediate the existing Windows VM

1. Open **Policy > Compliance** and find the two Episode 7 assignments at `rg-ep06-ama-dcr`. Verify their DCR parameter matches the original ID. Wait for evaluation; if needed, start a [resource-group policy scan](https://learn.microsoft.com/en-us/azure/governance/policy/how-to/get-compliance-data) and let it finish. Expected: Linux complies because the definition checks the **target DCR ID**, not who created the link or its name. Windows is noncompliant because that exact link is missing.
2. In **Policy > Remediation**, select **Create remediation task** and choose `ep07-windows-events` at the workload RG. Confirm the Windows VM is the intended target and start the task. Don't run tasks against the inherited initiative or the already-compliant Linux VM.
3. Inspect the task's deployments as well as its status. If it fails, check the deployment error, assignment principal, grant scope and propagation. If the narrow grants aren't sufficient, stop and have the platform owner review the missing action/scope; do not add subscription-wide access. Verify in the DCR's **Resources** list or rerun the Resource Graph query. Expect exactly one link to this DCR on each VM, with Linux's manual link unchanged.

**New versus existing:** when a `DeployIfNotExists` assignment is in `Default` mode, it can deploy the association after an eligible VM is created or updated in **this RG**; a compliance scan alone doesn't fix an existing VM. Here, leave `DoNotEnforce` and use the one remediation task so the before/after doesn't depend on timing or another VM. If your lab owner explicitly wants to try automatic onboarding, preview and redeploy only these assignments with `EP07_ENFORCEMENT_MODE=Default` on both commands, after the grants are present. Verify in-scope create/update behavior in the test RG and restore `DoNotEnforce` before the troubleshooting demo. Episode 12 covers new workload onboarding end to end; this group-scoped policy does not follow a VM into a different RG.

## 4. Prove fresh data in the shared workspace

From one Bash session, generate a new marker after both associations are verified. On Windows this writes an Application error with ID 100; on Linux it writes a `user.err` syslog entry.

```bash
RUN_TAG="EP07-$(date -u +%Y%m%dT%H%M%SZ)"
printf '%s\n' "$RUN_TAG"
az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-win --command-id RunPowerShellScript \
  --scripts "eventcreate /L APPLICATION /SO EP07 /T ERROR /ID 100 /D '$RUN_TAG Windows payload'; if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE }"
az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript \
  --scripts "logger -p user.err '$RUN_TAG Linux payload'; journalctl --since '5 minutes ago' --no-pager | grep -F '$RUN_TAG'"
```

Check the guest command output. In the **existing ALZ shared workspace > Logs**, run the two [payload queries](queries/demo.kql), each with that exact tag. Expect the Windows marker in `Event` and the Linux marker in `Syslog`, after AMA has loaded the rule and ingestion catches up. A green policy, an association, and a heartbeat do not prove either payload arrived. If a table or the marker is missing, check the matching VM's association, the DCR destination and source filters, then use Episode 8's troubleshooting steps.

## Keep the lab for Episodes 8–12

This episode creates no compute, workspace or DCR, but the existing VMs, disks, NAT gateway, public IP and shared-workspace ingestion can still cost money. Deallocate between sessions if appropriate; start again before using the guests. Keep `rg-ep06-ama-dcr`, both VMs, `dcr-ep06-events`, the two workload associations and this policy configuration for the later labs. See the [platform handoff](../../docs/platform-handoff.md).

After Episode 12, or to undo just this episode, note the two system-assigned principal IDs before deleting anything. In the workload RG's **Access control (IAM)**, remove only those two principals' **Monitoring Contributor** grants at this RG. In the DCR's **Access control (IAM)**, remove only their **Reader** grants on the DCR. Then delete only the two Episode 7 assignments from the workload RG. Assignment deletion does not remove association resources already written by remediation. If undoing only Episode 7, remove just the Windows association identified by its exact DCR ID and its policy-created name (`assoc-…`), not the Linux manual link or any baseline link. If retiring the entire lab, follow the handoff's teardown order. Leave ALZ and AMBA resources untouched.
