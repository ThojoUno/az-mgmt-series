# Azure Management Series

Code and notes for a video series that takes an empty Azure tenant to a governed, monitored and patched landing zone.

| Path | Contents |
|---|---|
| [docs/series-outline.md](docs/series-outline.md) | Episode plan |
| [episodes/00-zero-dollar-landing-zone](episodes/00-zero-dollar-landing-zone/README.md) | How much of a landing zone is free: script and demo lab |
| [episodes/06-ama-dcr](episodes/06-ama-dcr/README.md) | AMA, DCRs and associations: adding events and syslog to the landing zone's rules. Script and demo lab |
| [episodes/07-ama-at-scale](episodes/07-ama-at-scale/README.md) | AMA at scale with policy, identity and remediation: script and demo lab |
| [episodes/08-silent-vm](episodes/08-silent-vm/README.md) | Why a VM isn't reporting: script, broken lab and a check script |
| [episodes/09-patch-with-policy](episodes/09-patch-with-policy/README.md) | Patch rings, onboarding and alerts with policy: script and demo lab |
| [episodes/22-free-estate-report](episodes/22-free-estate-report/README.md) | A free daily report on unpatched and noncompliant VMs: script and demo lab |
| [accelerators/azure-update-manager](accelerators/azure-update-manager/README.md) | aumAccelerator v2: patch rings, onboarding policy and failure alerts |

The code is Bicep, built mainly on [Azure Verified Modules](https://aka.ms/avm). Try it in a test tenant first.

## License

[MIT](LICENSE)
