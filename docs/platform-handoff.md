# Series platform handoff

Use one **dedicated test** landing zone and keep a private copy of the table below. The public repository uses only placeholders. Never substitute an employer or customer subscription. The demo uses Azure DevOps and one subscription, a lab exception rather than the recommended production layout.

## Who owns which layer?

| Owner | Deploy once or reuse | Later episodes must not recreate |
|---|---|---|
| ALZ accelerator (3 bootstrap; 4 platform deployment; 5 governance verification) | Management groups, subscription placement, shared logging workspace, agent identity, baseline DCRs, baseline monitoring and periodic assessment policies. Record any enabled diagnostics or Service Health assignments. | The logging foundation or anything ALZ policy is already deploying. Verify inheritance/outputs and remediate the existing assignment at the narrowest appropriate scope. |
| Workload lessons (6–9, 12) | Approved disposable workload resources and narrowly scoped additions: episode 6's event/syslog DCR, episode 7's association policy for that DCR, episode 9's patch schedule and tag-scoped assignment where none exists. | A second workspace, baseline DCR or AMA provisioning path, duplicate assessment policy, or a parallel baseline alert stack. |
| Azure Monitor Baseline Alerts (AMBA, 10–11) | Inventory first. Use the upstream ALZ pattern for selected missing baseline coverage. Reuse existing AMBA assignments and configure thresholds/routing through the owning policy. | A parallel action group, processing rule, or alert for the same signal and scope. In particular, check ALZ's Service Health assignment before enabling overlapping AMBA coverage. |
| Extras (0, 22) | Read the existing deployment and assessment data. The optional episode 22 publisher is a separate application, not a deployment of policy, monitoring or alerting. | Governance, assessment, logging or alerts already supplied by ALZ or AMBA. |

**Order:** 1 (read-only preview), 2 (plan), 3 (bootstrap), 4 (deploy/verify), 5 (verify governance), 6–9 (operate and extend the platform), 10 (apply or verify AMBA), 11 (tune), 12–13 (onboard and operate). Extras 0 and 22 are optional after 11; 22 is on hold pending report verification. If a scope already has the owning deployment, **inspect and reuse it** rather than running another deployment. If required state is missing, go back to the owning episode.

## Handoff record (fill out privately)

| Value | Source of truth | Used by |
|---|---|---|
| Test tenant, subscription ID, landing-zone root and Online management group IDs | Ep2 worksheet; Ep4 check actual placement | All labs |
| Accelerator, bootstrap and PowerShell module versions; repo/PR and deployment evidence | Ep3/4 | 4–5, 13 |
| Logging resource group, workspace resource ID and region | Ep4 deployed outputs—not a guessed name or subscription | 6–8, 10–11 |
| Agent user-assigned identity resource ID; baseline DCR IDs and purposes | Ep4 deployed outputs/configuration | 5–8, 10 |
| Effective `Deploy-VM-Monitoring` and `Enable-AUM-CheckUpdates` assignment IDs, scopes and effect | Ep5 actual inherited assignments; configuration varies | 6–9, 12 |
| Workload resource group, approved Windows and Linux VM names and resource IDs, and one fresh baseline heartbeat per VM | [Select the existing workload](#select-the-existing-workload) in Ep6 | 6–12 |
| Episode 6 events/syslog DCR resource ID, workspace destination and expected streams | Ep6, then association/compliance evidence from Ep7 | 7–8, 12 |
| Effective patch tags, schedule IDs, assignment IDs and opt-in scope | Ep9; note separately who owns assessment and installation | 9, 12, 22 |
| AMBA release, initiative/assignment IDs and scopes, rule IDs, receiver/routing, overlap decisions | Ep10/11 | 0, 11–13 |

Record dated evidence per step: a passed pipeline is not proof of effective policy; an agent extension or association isn't proof of fresh telemetry; a schedule assignment isn't proof of installation; a fired alert isn't proof of delivery.

## Select the existing workload

For Episodes 6–9, use the same two approved, disposable VMs in **one** test workload resource group. Do not create replacement VMs to match example names. In Bash, set the inputs once per shell session or source a settings file from your git-ignored `private/` directory that exports `AZURE_CONFIG_DIR` and sets `RG`, `WIN_VM`, and `LINUX_VM`. Then perform the account and VM checks below even if you used a settings file. Never use the default CLI profile by accident.

```bash
export AZURE_CONFIG_DIR='<absolute path to the test Azure CLI profile>'
RG='<existing test VM resource group>'
WIN_VM='<existing Windows test VM name>'
LINUX_VM='<existing Linux test VM name>'
```

```bash
az account show --query '{subscription:name,state:state, subscriptionId:id,tenantId:tenantId}' -o table
```

Stop unless the tenant and subscription match your private handoff and the subscription is enabled. Keep the real IDs out of recordings and commits. After confirming the account, look up the actual VM IDs:

```bash
WIN_ID=$(az vm show -g "${RG:?set the test workload resource group}" -n "${WIN_VM:?set the Windows test VM}" --query id -o tsv)
LINUX_ID=$(az vm show -g "${RG:?set the test workload resource group}" -n "${LINUX_VM:?set the Linux test VM}" --query id -o tsv)
printf 'Windows VM resource ID: %s\nLinux VM resource ID: %s\n' "${WIN_ID:?Windows test VM not found}" "${LINUX_ID:?Linux test VM not found}"
az vm list -g "$RG" --query '[].{VM:name,OS:storageProfile.osDisk.osType}' -o table
```

Confirm that both IDs belong to the approved subscription and that the names match the Windows and Linux OS types in the table. Stop if either lookup fails or if they resolve to the same VM. When assigning policy in Episodes 7 and 9, proceed only in a workload group containing exactly the two approved lab VMs. Selecting two IDs in a *query* does not limit a resource-group-wide *assignment*.

Save `RG`, `WIN_VM`, `LINUX_VM`, and the printed `WIN_ID` / `LINUX_ID` in your private handoff. Use the full IDs for `REPLACE_WITH_WINDOWS_VM_RESOURCE_ID` and `REPLACE_WITH_LINUX_VM_RESOURCE_ID` in local query copies. Copy the Episode 6 DCR ID from its **Overview** or **Properties** in Azure for queries that ask for it. If Episode 6's optional VM template is needed because no approved workload exists, set `RG`, `WIN_VM`, and `LINUX_VM` to its documented names after the approved deployment and carry them forward unchanged. Use the dedicated test CLI profile either way. Run each episode's commands from that episode's directory in the same Bash session, or reload and verify the handoff at the start of a new session.

## Continue or retire the workload

- Keep the episode 6 VMs, episode 7 rule associations and assignment, and episode 9 schedule evidence through episodes 10–12. For episode 12's new disposable VM, use the same lab workload group if the lesson needs the group-scoped episode 7 association and episode 9 ring policy. A VM in another resource group won't inherit those assignments. For that alternative, document the missing scope and extend only the owning workload configuration after an overlap check and approval; don't redeploy ALZ or AMBA.
- When retiring the exercises, finish any maintenance run and use episode 9's cleanup to detach the workload's schedule and retire only the lesson's opt-in assignments. Remove only episode 7's association assignments and identity grants. Remove the lesson-owned association(s) before deleting the episode 6 events DCR, then remove the disposable workload group only if all its resources were created for the lab. Preserve shared resources and workload assets supplied by the learner. Follow the episode guides for exact names and approval checkpoints; never use a whole-platform cleanup command for an episode.