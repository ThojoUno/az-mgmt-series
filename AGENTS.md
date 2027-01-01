# Azure Management Series: agent instructions

A video series that takes one Azure environment from an empty tenant to a governed, monitored and patched landing zone. It covers the Azure Landing Zones (ALZ) accelerator, management groups, policy, the Azure Monitor Agent (AMA) and data collection rules (DCRs), Update Manager, and Azure Monitor Baseline Alerts (AMBA).

## Start here

1. Read `docs/series-outline.md`. It sets the episode order and scope.
2. Read `private/handoff.md` if it exists. Git ignores it. It holds the test environment details, current state, decisions and open items.
3. If `private/handoff.md` is missing, you can still write and edit, but don't run anything against Azure. Ask which tenant to use first.

## Public repo

- Never commit customer names, real tenant or subscription IDs, tenant names, or work email addresses. Use placeholders such as `00000000-0000-0000-0000-000000000001` and `contoso.com`.
- Keep real settings in `*.local.bicepparam` files and private notes in `private/`. Git ignores both.
- Check the full diff for private details before every commit.

## Code

- Use Bicep with [Azure Verified Modules](https://aka.ms/avm). Don't use ALZ-Bicep or CARML.
- Compile changed templates with `az bicep build --file <file> --stdout` and fix every warning.
- Test the accelerator from `accelerators/azure-update-manager` with `pwsh -Command "Invoke-Pester -Path tests -Output Detailed"`. The tests don't contact Azure.

## Azure

- Use only the test tenant named in `private/handoff.md`, through its separate CLI login. Never use an employer or customer tenant.
- Set `AZURE_CONFIG_DIR` in the same command as every `az` call, because the default login belongs to a different tenant.
- Confirm the tenant with `az account show` before any other Azure command.
- Run validation and a what-if first. Then show the result and ask before deploying, registering providers or deleting anything. Approval for one deployment doesn't cover the next.
- Existing VMs that `private/handoff.md` lists as test machines can be used in any test. Ask before touching any other existing VM.

## Episodes

- Each episode solves one specific problem and includes a script and a lab guide. Follow the [series outline](docs/series-outline.md) and [platform handoff](docs/platform-handoff.md): publish the ALZ deployment before dependent labs and verify or deploy AMBA before using or tuning its alerts.
- Do not create or redeploy a component owned by the ALZ accelerator or AMBA in a downstream lab. Inspect existing state and use the owning configuration. New workload resources and explicitly missing, scoped extensions are allowed; keep a verifiable handoff to the next episode.
- Use `episodes/NN-short-name/` with `README.md` (lab guide) and `script.md`. Add `lab/` only when there are lab files or diagnostics. Read-only lessons do not need a deployment template.
- Check technical claims against Microsoft Learn, and list the sources and the date checked in the script.
- Mark anything not yet proven in a real deployment. Don't present an expected result as a tested one.
- Lab guides say what costs money and end with cleanup steps.
- Content comes first on screen. The presenter's camera picture is small or absent.

## Git

- Work on a branch and open a pull request. Don't push to the default branch directly.
- Don't merge without approval.
