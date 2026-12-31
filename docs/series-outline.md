# Empty Tenant to Managed Landing Zone

Working outline. The Azure Landing Zones (ALZ) accelerator is the foundation, and every later episode adds one layer to it. Azure Monitor Baseline Alerts (AMBA) is the top layer. **Release order: 8, 9, then 0 to 7,** then the rest in order. Episode numbers don't change.

| # | Episode | Layer | Viewer ends up with |
|---|---|---|---|
| 0 | How much of a landing zone can you build for $0? | Standalone | A governed, monitored subscription with no bill |
| 1 | The finished environment | All | A reason to watch the rest |
| 2 | Plan your landing zone | Foundation | A one-page decision sheet: hierarchy, subscriptions, naming and tags |
| 3 | Accelerator prerequisites and bootstrap | Foundation | Identities, repo and pipelines |
| 4 | Platform deployment: hierarchy, subscription placement and logging | Foundation | A working hierarchy, a shared workspace, an agent identity and ALZ's three data collection rules (DCRs) |
| 5 | Policy governance: inheritance, effects, exemptions and tags | Foundation | Guardrails they understand, and the tags chosen in episode 2 |
| Bonus | Teach Claude Code the ALZ accelerator | Foundation | A skill they can install, test and improve |
| 6 | What ALZ monitors, and what it misses | Monitoring | ALZ's DCRs explained, plus a rule for event logs and syslog |
| 7 | Monitoring at scale with policy, identity and remediation | Monitoring | Old and new VMs that onboard through policy |
| 8 | Why is my VM not reporting? | Monitoring | A troubleshooting method |
| 9 | **Patch every VM with policy** | Patching | Patch rings and failure alerts |
| 10 | Deploying Azure Monitor Baseline Alerts | Alerts | Baseline alerts across the estate |
| 11 | Tuning AMBA: thresholds, routing, noise | Alerts | Alerts people act on |
| 12 | Onboarding a new workload | All | Proof that it works together |
| 13 | Day 2: upgrades, drift and cost | All | A platform they can maintain |
| 22 | A free daily report on your VMs | Patching | One private page showing what needs patching |

Episode 22 stands alone and works best after 9. Numbers 14 to 21 are held for the [roadmap proposal](roadmap-expansion.md).

**Later:** aumAccelerator v2 code walkthrough, and Enterprise Policy as Code.

## Order

- **Episodes 8 and 9 come first.** Their labs work without the landing zone, so they test demand early.
- **Build and record the rest of 2 to 11 in order.** Each lab starts from the environment the previous episode left behind. Episode 6 needs the landing zone from episodes 3 to 5.
- **Record episode 1 after episode 11, and publish it before episode 2.** It shows the finished environment.
- **Episode 0 stands alone.** It builds a small model by hand to show what's free, not the ALZ platform, and no later episode needs it. Its lab needs its own empty subscription, because its policy blocks changes to VMs.
- **The bonus episode follows episode 5** and isn't needed for any later episode.
- **Each episode still solves one problem.** Open with that problem, then recap the platform in a sentence or two for viewers who arrive from search.

## What each layer adds

| Layer | Comes with ALZ | Added in this series |
|---|---|---|
| Tagging | No tag policies assigned by default | Policies for the required tags |
| Monitoring | Workspace, agent identity, DCRs for VM insights, change tracking and Defender for SQL, and the policy that installs the agent and connects VMs | A DCR for Windows events and syslog, and the policy that connects it |
| Patching | A check for missing updates (`Enable-AUM-CheckUpdates`) | Patch rings, schedules and failure alerts |
| Alerts | Nothing | AMBA. Its VM heartbeat alert needs the agent data from episodes 6 to 8 |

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
3. **Write the episode 2 decision sheet**, using the settings both runs needed.
4. **Write the three install guides** from what happened in both runs. Show Azure DevOps on screen and explain what differs on GitHub.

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

## Episodes 6 to 8: rework

The merged drafts build their own workspace, rules and policy assignment. Move them onto the platform from episodes 4 and 5.

| Episode | Keep | Change |
|---|---|---|
| 6 | The agent, rule and association explanation, and the event filter demo | **Reworked on December 30, 2026.** It starts from ALZ's three DCRs and adds one rule for events and syslog. The Linux half is tested, the Windows half isn't |
| 7 | Two identities, and remediating existing VMs | Use the `Deploy-VM-Monitoring` assignment that's already there. Assign only the policy for the new rule |
| 8 | The five checks and `check-vm.sh` | Break VMs that the landing zone onboarded |

## Episode 9: Patch every VM with policy

**Promise:** by the end, a new VM joins the right patch ring without anyone touching it.

1. **Hook:** open a calendar for July 2026. "Second Wednesday" is the 8th and Patch Tuesday is the 14th. My own accelerator had this bug.
2. **How it fits together:** assessment, maintenance configuration, assignment. It doesn't need the Azure Monitor Agent.
3. **What ALZ already gives you:** find the `Enable-AUM-CheckUpdates` assignment. Assessment is covered, scheduling is not.
4. **Build the rings:** dev the day after Patch Tuesday, prod seven days later.
5. **Deploy safely:** `DoNotEnforce`, review compliance, then `Default`.
6. **Prove it:** create a VM and watch policy attach it, then remediate an existing VM.
7. **Break it:** cause a failed patch run and show the alert arriving.
8. **Set up AMBA for later:** why v1's alert processing rule would have caught every AMBA alert too.

**Demo needs:** a test tenant, one Windows VM, one Linux VM, one Arc server, and a patch run completed before recording.

**Short:** "The Patch Tuesday bug in my own accelerator", cut from the hook.
