# Azure Management Series

Code and notes for a video series that takes an empty Azure tenant to a governed, monitored and patched landing zone.

**Start in order:** preview (1), plan and bootstrap (2–3), deploy the ALZ accelerator (4), verify governance (5), then run the dependent labs (6–9). Add or verify AMBA in 10 and tune it in 11. Later episodes reuse both deployments. [Platform handoff and ownership](docs/platform-handoff.md).

| Path | Contents |
|---|---|
| [docs/series-outline.md](docs/series-outline.md) | Episode plan |
| [01 — Finished environment](episodes/01-from-empty-to-governed/README.md) | Read-only preview |
| [02 — Plan the landing zone](episodes/02-plan-your-landing-zone/README.md) | Complete the decision sheet |
| [03 — Bootstrap ALZ](episodes/03-alz-bootstrap/README.md) | Prepare the Azure DevOps repo, pipelines and identities |
| [04 — Deploy the platform](episodes/04-alz-platform/README.md) | Deploy through the accelerator and verify the handoff |
| [05 — Verify governance](episodes/05-policy-governance/README.md) | Inspect effective policy and add a missing tag guardrail if needed |
| [episodes/06-ama-dcr](episodes/06-ama-dcr/README.md) | AMA, DCRs and associations: adding events and syslog to the landing zone's rules. Script and demo lab |
| [episodes/07-ama-at-scale](episodes/07-ama-at-scale/README.md) | Associate only the episode 6 DCR at scale, using the existing monitoring foundation |
| [episodes/08-silent-vm](episodes/08-silent-vm/README.md) | Why an existing VM isn't reporting: diagnostic guide and checker, no new stack |
| [episodes/09-patch-with-policy](episodes/09-patch-with-policy/README.md) | Patch scheduling for the same workloads; reuse inherited assessment |
| [episodes/10-amba-baseline](episodes/10-amba-baseline/README.md) | Find alert gaps and apply or verify the upstream AMBA baseline |
| [episodes/11-amba-tuning](episodes/11-amba-tuning/README.md) | Tune an existing baseline rule and verify delivery |
| [00 — What does our landing zone cost?](episodes/00-zero-dollar-landing-zone/README.md) | Optional after AMBA: inspect the actual bill and guardrails without deploying anything |
| [episodes/22-free-estate-report](episodes/22-free-estate-report/README.md) | Optional: existing estate data; web publisher on hold pending verification |
| [accelerators/azure-update-manager](accelerators/azure-update-manager/README.md) | aumAccelerator v2: patch rings, onboarding policy and failure alerts |

The code is Bicep, built mainly on [Azure Verified Modules](https://aka.ms/avm). Try it in a test tenant first.

## License

[MIT](LICENSE)
