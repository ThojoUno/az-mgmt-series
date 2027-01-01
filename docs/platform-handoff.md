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
| A named disposable workload resource group, Windows and Linux VM IDs and one fresh baseline heartbeat per VM | Ep6 uses `rg-ep06-ama-dcr`, `vm-ep06-win` and `vm-ep06-linux` as examples | 7–12 |
| Episode 6 events/syslog DCR resource ID, workspace destination and expected streams | Ep6, then association/compliance evidence from Ep7 | 7–8, 12 |
| Effective patch tags, schedule IDs, assignment IDs and opt-in scope | Ep9; note separately who owns assessment and installation | 9, 12, 22 |
| AMBA release, initiative/assignment IDs and scopes, rule IDs, receiver/routing, overlap decisions | Ep10/11 | 0, 11–13 |

Record dated evidence per step: a passed pipeline is not proof of effective policy; an agent extension or association isn't proof of fresh telemetry; a schedule assignment isn't proof of installation; a fired alert isn't proof of delivery.

## Continue or retire the workload

- Keep the episode 6 VMs, episode 7 rule associations and assignment, and episode 9 schedule evidence through episodes 10–12. For episode 12's new disposable VM, use the same lab workload group if the lesson needs the group-scoped episode 7 association and episode 9 ring policy. A VM in another resource group won't inherit those assignments. For that alternative, document the missing scope and extend only the owning workload configuration after an overlap check and approval; don't redeploy ALZ or AMBA.
- When retiring the exercises, finish any maintenance run and use episode 9's cleanup to detach the workload's schedule and retire only the lesson's opt-in assignments. Remove only episode 7's association assignments and identity grants. Remove the lesson-owned association(s) before deleting the episode 6 events DCR, then remove the disposable workload group only if all its resources were created for the lab. Preserve shared resources and workload assets supplied by the learner. Follow the episode guides for exact names and approval checkpoints; never use a whole-platform cleanup command for an episode.