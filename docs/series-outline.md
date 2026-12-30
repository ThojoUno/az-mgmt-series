# Empty Tenant to Managed Landing Zone

Working outline. Episodes 6 to 9 stand alone, so record those first to test demand. **Release order: 8, 9, 6, 7,** then 1 to 5. Episode numbers don't change.

| # | Episode | Viewer ends up with |
|---|---|---|
| 1 | The finished environment | A reason to watch the rest |
| 2 | Accelerator prerequisites and bootstrap | Identities, repo and pipelines |
| 3 | Management groups and subscription placement | A working hierarchy |
| 4 | Platform deployment | Logging and connectivity |
| 5 | Policy governance: inheritance, effects, exemptions | Guardrails they understand |
| 6 | AMA, DCRs and DCR associations | A clear picture of how data flows |
| 7 | AMA at scale with policy, identity and remediation | VMs that onboard automatically |
| 8 | Why is my VM not reporting? | A troubleshooting method |
| 9 | **Patch every VM with policy** | Patch rings and failure alerts |
| 10 | Deploying Azure Monitor Baseline Alerts | Baseline alerts across the estate |
| 11 | Tuning AMBA: thresholds, routing, noise | Alerts people act on |
| 12 | Onboarding a new workload subscription | Proof that it works together |
| 13 | Day 2: upgrades, drift and cost | A platform they can maintain |
| 22 | A free daily report on your VMs | One private page showing what needs patching |

Episode 22 stands alone and works best after 9. Numbers 14 to 21 are held for the roadmap proposal in pull request 10.

**Later:** aumAccelerator v2 code walkthrough, and Enterprise Policy as Code.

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
