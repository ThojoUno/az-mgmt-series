# Episode 3: Bootstrap the ALZ accelerator in Azure DevOps

**Start with:** the [episode 2 decision sheet](../02-plan-your-landing-zone/lab/decision-sheet.md), PowerShell 7, Git, Azure CLI, and a private Azure DevOps organization/project in the dedicated test tenant. This guide stops at bootstrap: repository, pipelines, identities, access and the intermediate root. The platform PR, logging, and workload placement are in [episode 4](../04-alz-platform/README.md).[6][20]

**Rehearsed in the repo:** Bicep accelerator **v2.6.0**, bootstrap **v7.3.4**, ALZ PowerShell module **7.1.5**, Azure DevOps, December 30, 2026. The pins and upstream source are explicit.[29][30][31] This written guide was not rerun against Azure. Don't switch to `latest` or bypass a version/requirements check to follow these instructions; if the pinned module is no longer accepted, stop and revalidate a version set before changing it.

If this lab already has an accelerator-managed Azure DevOps bootstrap, verify its repo, identities and approvals below and reuse it. Do not create a second bootstrap for the same hierarchy.

## 1. Confirm the two sides of the bootstrap

- **Azure:** Use a separate, already authenticated CLI profile for the lab. Your bootstrap operator needs Owner on each target platform subscription and on the selected parent management group, plus User Access Administrator at Azure root scope `/` for the pinned Bicep route. Arrange temporary root access and who removes it.[26]
- **Azure DevOps:** Confirm the directory matches the lab. In **Organization settings > Billing**, save a valid subscription link, then confirm a Microsoft-hosted parallel job under **Parallel jobs**. Microsoft's current parallel jobs page says the free private-project grant follows billing; don't depend on the old request form. The repo saw a spending-limited subscription refused and a delay before a granted job found a hosted agent. If needed, use an approved pay-as-you-go billing subscription in the same directory without removing the spending limit from the lab subscription. Don't put a billing-only subscription into the accelerator.[8][21]
- **Bootstrap authorization:*** Create the short-lived, organization-scoped first PAT using the accelerator's documented scopes. Enter it only at the sensitive prompt. With hosted agents there is no second runner PAT. Pick a distinct project and main repo name, and name the person who will approve the apply service connection.[7][25]

With the separate profile already signed in, start in a fresh PowerShell session. Run the tenant check off camera; if the tenant or subscription is wrong, stop. Keep that CLI profile set for the whole PowerShell process so child tools inherit it.

```powershell
$env:AZURE_CONFIG_DIR = '<dedicated-test-cli-profile-directory>'; az account show --query '{tenant:tenantId,subscription:id}' --output json
Install-PSResource -Name ALZ -Version 7.1.5 -Scope CurrentUser -Repository PSGallery -TrustRepository
Import-Module ALZ -RequiredVersion 7.1.5
Get-Module ALZ | Select-Object Name,Version
```

## 2. Generate inputs and preview only

Set your working directory to a fresh local folder outside this repository. Start the wizard with the two release pins. Choose **Bicep** (not Bicep classic) and **Azure DevOps**. At the file review step, use the generated `config/inputs.yaml` and `config/platform-landing-zone.yaml`; mirror the [input checklist](lab/input-checklist.md). Run the repo's local preflight against the generated config before continuing.[6][29][36]

```powershell
Deploy-Accelerator -bootstrap_module_version v7.3.4 -starter_module_version v2.6.0
```

```bash
python3 "<series-repo>/.claude/skills/alz-accelerator/scripts/preflight.py" --config "<bootstrap-work-folder>/config"
```

Resolve every `FAIL` and review each `WARN` before proceeding. Keep `auto_approve` off. When the Terraform plan prompts for apply, **type `n`, not Enter**. Enter selects Yes in the pinned module. Review the creation of the intermediate root, bootstrap RG and pipeline identities, Azure DevOps objects, role definitions and assignments, and provider registrations. An automatic subscription move, objects in an unexpected tenant, or an unexplained deletion is a stop. A plan and a completed apply are not the same thing. See the repo's [bootstrap reference](../../.claude/skills/alz-accelerator/references/bootstrap.md).

## 3. Apply only the reviewed bootstrap

After approval, run the pinned module with the reviewed files and the same working folder. This produces a fresh plan; compare it to the reviewed one. Explicitly choose `y` only when it still matches the approved scope. Don't trust a generic success banner after a declined prompt; verify the actual objects.

```powershell
Deploy-Accelerator -bootstrap_module_version v7.3.4 -starter_module_version v2.6.0 `
  -inputConfigFilePaths @('./config/inputs.yaml', './config/platform-landing-zone.yaml') `
  -output_folder_path (Get-Location).Path
```

If the repo name clashes or `Microsoft.CustomProviders` is rejected, stop and follow the specific [known issue](../../.claude/skills/alz-accelerator/references/known-issues.md). For the provider failure, the tested workaround was a local `modules/azure/local_override.tf` in the downloaded bootstrap listing the pinned defaults minus that one blocked provider; review a fresh plan before approving. These aren't reasons to retry unchanged or grant broader access.

## 4. Check and hand off

- In Azure DevOps, confirm the project is private, the generated repo exists, CI and delivery pipelines exist, and the deploy/apply service connection has the expected approval check and approver. Check that no delivery has been approved.[25]
- In Azure, confirm the new intermediate root under its intended parent, the bootstrap RG and distinct plan/apply identities, and the intended scope of their access. Confirm the lab subscription has **not** moved. The logging workspace and the Online placement are not bootstrap outputs.
- Clone the generated repo without changing `main`. The [episode 4 lab](../04-alz-platform/README.md) stages the first real deployment and uses these objects. Do not merge platform changes in this episode.

## Cost and cleanup

Check hosted job minutes/paid parallelism and the bootstrap plan for any billed components. This lab uses hosted jobs and doesn't request private networking or self-hosted agents.[8]

Revoke the setup PAT once bootstrap and any required repairs are complete; clear transient token material and saved plans, and keep the generated working folder and Terraform state secured for maintenance. Remove any temporary **human** root elevation once bootstrap/repairs finish and confirm you retain the access needed for the later approved placement step; do not remove the pipeline roles or identities needed for episode 4. If abandoning the lab, separately preview and approve removal of the named bootstrap objects; don't delete the whole subscription or run a blanket cleanup.

## Sources

[6] https://azure.github.io/Azure-Landing-Zones/accelerator/2_bootstrap — Bootstrap prerequisites and command

[7] https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/azuredevops — Azure DevOps prerequisites and PAT scopes

[8] https://learn.microsoft.com/en-us/azure/devops/pipelines/licensing/concurrent-jobs?view=azure-devops — Azure Pipelines parallel jobs

[20] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/implementation-options — Platform deployment options

[21] https://learn.microsoft.com/en-us/azure/devops/organizations/billing/set-up-billing-for-your-organization-vs?view=azure-devops — Set up Azure DevOps billing

[25] https://learn.microsoft.com/en-us/azure/devops/pipelines/process/approvals?view=azure-devops — Azure Pipelines approvals

[26] https://azure.github.io/Azure-Landing-Zones/accelerator/1_prerequisites/platform-subscriptions — Platform subscriptions

[29] https://github.com/Azure/alz-bicep-accelerator/tree/v2.6.0 — Bicep starter release v2.6.0

[30] https://github.com/Azure/accelerator-bootstrap-modules/tree/v7.3.4 — Bootstrap v7.3.4 source

[31] https://www.powershellgallery.com/packages/ALZ/7.1.5 — ALZ PowerShell module 7.1.5

[36] https://github.com/Azure/ALZ-PowerShell-Module/blob/v7.1.5/src/ALZ/Public/Deploy-Accelerator.ps1 — ALZ 7.1.5 bootstrap command source
