# Empty Tenant to Managed Landing Zone

**Core release order:** 1 to 13. Episode 1 is a read-only preview filmed after episode 11. Episode 4 deploys the Azure Landing Zones (ALZ) accelerator. No dependent lab comes before it. Episode 10 applies or verifies Azure Monitor Baseline Alerts (AMBA) on that same platform. Episodes 0 and 22 are optional extras after 11; their numbers do not determine placement.

The [platform handoff](platform-handoff.md) is the contract between episodes. Reuse what ALZ or AMBA already owns. If baseline coverage is missing, return to the owning episode rather than deploying a second copy.

| # | Episode | Layer | Viewer ends up with |
|---|---|---|---|
| 0 | What does our Azure landing zone actually cost? | Optional, read-only | A cost breakdown of the existing ALZ/AMBA platform |
| 1 | The finished environment | All | A reason to watch the rest |
| 2 | Plan your landing zone | Foundation | A one-page decision sheet: hierarchy, subscriptions, naming and tags |
| 3 | Accelerator prerequisites and bootstrap | Foundation | Identities, repo and pipelines |
| 4 | Platform deployment: hierarchy, subscription placement and logging | Foundation | A working hierarchy, a shared workspace, an agent identity and ALZ's three data collection rules (DCRs) |
| 5 | Policy governance: inheritance, effects, exemptions and tags | Foundation | Guardrails they understand, and the tags chosen in episode 2 |
| Bonus | Teach Claude Code the ALZ accelerator | Foundation | A skill they can install, test and improve |
| 6 | What ALZ monitors, and what it misses | Monitoring | ALZ's DCRs explained, plus a rule for event logs and syslog |
| 7 | Monitoring at scale with policy, identity and remediation | Monitoring | Old and new VMs that onboard through policy |
| 8 | Why is my VM not reporting? | Monitoring | A troubleshooting method |
| 9 | Patch Azure VMs with policy | Patching | Verified assessment inheritance, opt-in patch rings and installation evidence |
| 10 | Deploying Azure Monitor Baseline Alerts | Alerts | Baseline alerts across the estate |
| 11 | Tuning AMBA: thresholds, routing, noise | Alerts | Alerts people act on |
| 12 | Onboarding a new workload | All | Proof that it works together |
| 13 | Day 2: upgrades, drift and cost | All | A platform they can maintain |
| 22 | A free daily report on your VMs | Patching | One private page showing what needs patching |

Episode 22 reuses the episode 9 assessment data and existing policy state. It is an optional extra after 11, on hold pending report and access verification. Numbers 14 to 21 are held for the [roadmap proposal](roadmap-expansion.md).

**Later:** aumAccelerator v2 code walkthrough, and Enterprise Policy as Code.

## Order

- **Build and record episodes 2 to 13 in dependency order.** Run the ALZ accelerator in episode 4. Check its effective configuration in episode 5 before using it in workload lessons.
- **Record episode 1 after episode 11 and publish it before episode 2.** It tours the finished environment without changing anything.
- **Episodes 6–9 use the same landing zone.** Keep a named disposable workload group and the episode 6 rule for later verification. Episode 8 is a symptom-first video, not a standalone deployment.
- **Deploy or verify AMBA in 10, then tune it in 11.** If it already exists, inspect and configure the owning assignments instead of redeploying them. No earlier episode installs parallel baseline alerts.
- **The tooling bonus follows episode 5.** Episode 0 is a read-only billing walkthrough after 11. Episode 22 is a separate reporting exercise, not a prerequisite.
- **Each episode solves one problem.** Point search viewers to the required owning episode and state what to check before proceeding.

## What each layer adds

| Layer | Comes with ALZ | Added in this series |
|---|---|---|
| Tagging | No tag policies assigned by default | Policies for the required tags |
| Monitoring | Workspace, agent identity, DCRs for VM insights, change tracking and Defender for SQL, and the policy that installs the agent and connects VMs | A DCR for Windows events and syslog, and the policy that connects it |
| Patching | A check for missing updates (`Enable-AUM-CheckUpdates`) if enabled | Patch rings and schedule assignments; verify actual run history separately |
| Alerts | Inventory the enabled configuration, including `Deploy-SvcHealth-BuiltIn` if present | AMBA for selected missing baseline coverage. The VM heartbeat alert needs working AMA telemetry; not every alert type needs AMA |

## One subscription

The demo uses one subscription. The accelerator recommends four for the platform, and two is the minimum it documents, for small businesses only. Say this on screen in episodes 2 and 4, and show the four-subscription layout as a diagram.

- Deploy the full management group tree. The platform groups exist but hold no subscription.
- Place the subscription under Landing zones > Online as the last step, so its VMs inherit the landing zone policies. Corp also denies public endpoints and expects private DNS.
- Deploy the shared workspace, identity and DCRs into the same subscription.
- Turn off the firewall, VPN and ExpressRoute gateways, Bastion and DDoS plan. The Bicep defaults turn them on, and nothing in this series needs them.
- Episode 12 onboards a new workload live. It covers creating a new subscription as a walkthrough only.

**Tested on December 30, 2026 (accelerator v2.6.0):** the full normal route worked with one subscription: bootstrap, pull request, check, approval and deployment through Azure DevOps. A second pull request then moved the subscription into Online. Policy alone connected a new Linux VM to the shared workspace in about 12 minutes, with heartbeats and performance data. An earlier trial from the command line did the same for a Linux and a Windows VM.

**Not yet proven:** the pipelines on GitHub, the network settings, and AMBA's own alert rules.

### Landing zone policies that affect the labs

| Policy | What to do |
|---|---|
| `Deny-Subnet-Without-Nsg` | Give every lab subnet a network security group |
| `Deploy-VM-Backup` | Leave it out. It sets up backup for VMs automatically, which costs money and makes cleanup harder |
| `Enable-DDoS-VNET` | Leave it out. The demo has no DDoS plan |
| `Deploy-MDFC-Config-H224`, `Deploy-SvcHealth-BuiltIn` | Set real email addresses or leave them out. They come with placeholders |
| `Deploy-VM-Monitoring` | Policy reached a new VM within two minutes, so open the page before creating the VM if you want a "before" shot |
| Defender for Endpoint | It failed on both test VMs, probably because Defender for Servers was on the Free tier. Leave it out or explain the failures |

## Episode 2: Plan your landing zone

**Promise:** by the end, the viewer has made the decisions the accelerator depends on, before running it.

- **Hierarchy:** what each management group is for, and why it follows policy needs instead of the org chart.
- **Subscriptions:** when to split them, the recommended four for the platform, and the one-subscription demo.
- **Naming:** a pattern, standard abbreviations, and which names are hard to change later. Use the accelerator's own names, such as `rg-alz-logging-eastus`, as the example.
- **Tagging:** a small required set (owner, cost center, environment, workload), and whether to audit, add or require each tag.
- **Other early decisions:** regions, access and network layout.

**Lab guide:** a one-page decision sheet. Episode 3 turns the answers into accelerator settings.

**Sources:** use Microsoft's public Cloud Adoption Framework guidance and write an original worksheet.

## Episodes 3 to 5: install guide

These episodes document how to install the accelerator. Each one gets a script and a lab guide.

| Episode | The lab guide covers |
|---|---|
| 3 | Prerequisites, permissions, running the bootstrap, and what it creates |
| 4 | Running the pipeline, management group and logging settings, placing the subscription, and turning off the costly networking |
| 5 | Which policies arrive, which to turn off for a lab, how to check them, and assigning the tag policies |

- **Show the normal route.** The bootstrap sets up the repo, pipelines and identities, and the pipelines deploy the templates.
- **Document our choices.** Cover the settings we changed, why, and the problems we hit. Link to Microsoft's accelerator docs for the full list of options, because they change between releases.
- **Name the tested version** in every guide.

### Problems to teach

Most belong to episodes 3 to 5. The last two are for later episodes.

These happened in our own runs, except where noted.

| Episode | Problem | What to show |
|---|---|---|
| 3 | A new Azure DevOps organization has no hosted pipeline job | Save billing first, then wait for the free job before running the bootstrap |
| 3 | Azure DevOps billing refused a subscription with a spending limit | Use a separate pay-as-you-go subscription for billing. Keep the limit |
| 3 | On a free GitHub organization, the bootstrap makes public repos that show your IDs | Check the plan before choosing GitHub. We read this in the docs and code, and didn't run it |
| 3 | Pressing Enter at the bootstrap's prompt applies the plan | Type `n` to stop, then plan and apply separately |
| 3 | The project and main repo had the same name | Set a different repo name |
| 3 | Azure refused to register `Microsoft.CustomProviders` | Leave it out with an override file |
| 4 | The generated files place one subscription in two groups | Empty both lists, then place it once, last |
| 4 | Saved queries are blocked in the new workspace | Turn off `forceCmkForQuery` in the template |
| 4 | The pipeline couldn't find the subscription | Move it under the new root management group first. The pipelines only have access there |
| 4 | The first check is green, but its what-ifs were skipped | Open the log, then preview from the command line |
| 4 | A one-line change shows hundreds of modified policies | Check creates and deletes first, then compare with the pull request |
| 4 | A step failed with a permission error, then passed | Let the pipeline retry. Access to a new management group takes time |
| 4 | A one-line change took 54 minutes to deploy | Every merge redeploys all 16 steps. Cut the wait in the edit |
| 5 | The default command-line list hides inherited policies | Query the API, then compare |
| 5 | A what-if says tags will be removed, but they're still there afterward | A what-if doesn't show what policy adds |
| 7 | An agent extension says "Creating" while its data is already arriving | Check the workspace, not only the extension status |
| 13 | The accelerator's cleanup command deletes every resource group in the subscription by default | Read the help and docs on screen. Delete named items instead. We didn't run it |

Work in this order:

1. **Done: trial the templates.** This gave us tested settings, timings and screenshots for episodes 4 and 5. Deploying from the command line isn't the install method to teach.
2. **Done: rehearse the bootstrap and pipelines** in a private Azure DevOps project. The first deployment took 60 minutes. Placing the subscription through a second pull request took 54.
3. **Complete the episode 2 decision sheet privately**, using the settings both rehearsals needed.
4. **Rehearse the published episode 3–5 guides** in a dedicated lab. Show Azure DevOps on screen; describe GitHub as an alternative, not an equivalent tested path.

## Bonus episode: Teach Claude Code the ALZ accelerator

**Promise:** by the end, the viewer can install our skill, see where it helps and where it doesn't, and improve it.

The skill is in [.claude/skills/alz-accelerator](../.claude/skills/alz-accelerator/SKILL.md). It covers planning, settings, checks, deployment and verification.

1. **Hook:** ask Claude to plan a one-subscription landing zone. Without the skill, the plan looks good but leaves subscription moves turned on.
2. **What a skill is:** instructions, reference files and a script. Show how each problem from episodes 3 to 5 became a line in the skill.
3. **Run the checker:** it finds a name clash and a subscription placed in two groups before anything is deployed.
4. **Test it fairly:** the same prompts with and without the skill, in clean folders, with the criteria written first and a grader that isn't told which is which.
5. **Show the honest result:** a clear gain on setup, and almost none on work it wasn't written for.
6. **Improve it live:** add guidance for changing a running platform, then retest the public IP prompt.
7. **Keep it safe:** it never handles tokens, and it asks before changing anything.

**Test result so far (December 30, 2026, one run per prompt):** 41 of 42 criteria with the skill and 35 without. The two new prompts scored 19 and 18 of 20. The skill has gained pipeline and cleanup guidance since then, which hasn't been tested this way. Rerun the tests before recording, and don't present these numbers as a benchmark.

**Before recording:** test the skill on a second person's setup, and recheck versions, prices and links.

## Episodes 6 to 8: one monitoring path

| Episode | Starting state | Lesson and handoff |
|---|---|---|
| 6 | ALZ logging, identity, DCRs and monitoring inheritance verified | Use disposable Windows and Linux workloads. Explain the baseline, then add one event/syslog DCR. Prove exactly one intended signal in the shared workspace. Retain the VMs and new rule for 7 and 8. |
| 7 | Episode 6 rule and shared workspace | Use policy for only the new association. Show inherited `Deploy-VM-Monitoring` alongside the narrower custom addition. Prove an existing VM can remediate; show what is expected for a new eligible VM. |
| 8 | Policy-onboarded VMs and known-good signals | Diagnose existing VMs with the five checks. Use labeled failure examples, then prove heartbeat and the expected payload on the current workload. Do not create a second workspace, identity, agent or DCR. |

## Episode 9: Patch Azure VMs with policy

Use the existing workload and effective `Enable-AUM-CheckUpdates`; don't reassign assessment. Keep the Patch Tuesday calendar hook. Add only missing, tag-scoped maintenance scheduling. Show a tagged and untagged case, then distinguish assessment records, effective schedule, and actual installation history. Do not install alert rules or routing here. Use an explicitly approved test window, and show a live installation outcome only after a run has occurred.

## Episodes 10 to 13: verify operations on the same platform

- **10 — AMBA:** Inventory existing rules and policy ownership, including ALZ's Service Health configuration. Use the upstream ALZ pattern for identified gaps, or reuse the deployed pattern. Prove a selected rule and delivery; do not layer a second baseline.
- **11 — Tune:** Change one threshold and one route or suppression in the owning configuration. Verify a target notification and one unrelated control. Don't assume every Update Manager failure signal is covered by AMBA.
- **12 — Onboard:** Put one new disposable VM in the same Online workload resource group. Check the existing episode 7/9 assignments and their enforcement mode first; if approved, update the existing assignment to enforce, or show an explicitly scoped remediation and label it as such. Prove governance, fresh telemetry, patch schedule and alert coverage. A new subscription or scope is a walkthrough only.
- **13 — Day 2:** Show one pinned upgrade through the owning pipeline and one reversible drift fix. Inspect costs without rebuilding. Retire just the resources owned by the exercises, not the platform.
