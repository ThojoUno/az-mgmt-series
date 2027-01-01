# Bootstrap Azure Landing Zones without deploying the platform yet

**Length:** about 7 minutes. **Rehearsal:** the repo records a successful December 30, 2026 Azure DevOps run with Bicep starter **v2.6.0**, bootstrap **v7.3.4** and ALZ PowerShell **7.1.5**.[29][30][31] This exact guide and filming sequence have not been rerun. Screen first, camera small or off.

## 0:00 Hook — two jobs, two approvals

> **Screen:** Diagram: bootstrap → private repo, pipeline identities, intermediate root; platform delivery → hierarchy, logging and workload placement. Highlight only the first half.

The bootstrap gives the pipeline a place to run and permission to do its job. It doesn't deploy the landing zone we're building for our workloads. Today we stop when the pipeline is ready, not after delivery.[6][20]

## 0:45 The three checks before setup

> **Screen:** Show the lab tenant confirmation, hosted job count and planned roles as a cropped view or diagram, not a live sign-in.

First, the right tenant. Second, enough access for bootstrap to delegate its own access. That's Owner on the parent and on the platform subscription, and temporary User Access Administrator at Azure root scope for this route.[26]
Third, Azure DevOps needs a hosted job. Save the billing link, then look at the job count. We hit a spending-limit refusal and later a wait for the hosted agent. Don't remove the limit or start changing Bicep to fix an empty agent pool.[8][21]

## 2:10 Translate the decision sheet

> **Screen:** In [the input checklist](lab/input-checklist.md), highlight the three pins, Bicep/Azure DevOps, and the one-subscription inputs. Show the preflight results for the prepared files.

We're building Bicep, but the setup tool uses Terraform for this first step. The temporary token is for the bootstrap, not a setting you commit or show.[6][7]
Set the project and repo names differently. Use the same lab subscription for management and connectivity, and turn automatic subscription moves off. Our final move happens next episode.

## 3:30 The prompt that defaults to Yes

> **Screen:** Crop the plan summary and confirmation. Type `n` visibly on the plan-only run.

It looks like pressing Enter will dismiss the screen. It won't; Yes is the default here. Type N. Now we can review the intermediate root, the plan and apply identities, the registration list and the roles without accepting the changes. If it plans to move the subscription today, we've got the configuration wrong.

> **Screen:** Cut to a fresh matched plan that the operator approved. Show only the approved scope and the bootstrap outputs after it finishes.

We run it again using the same files, compare the new plan, then apply only the approved bootstrap. If a provider registration is rejected, inspect the error; the repo documents how we excluded the one blocked provider and checked the new plan.

## 5:35 Stop at the handoff

> **Screen:** Private project and generated repo; CI and delivery; apply connection approval check; intermediate group above an empty branch.

Here's the repo and here are the pipelines. This approval is on the apply connection; it isn't just a line of YAML. The lab subscription hasn't moved. Next time, we'll review the generated files before any changes go to `main`.[25]

**Before recording:** Follow the [lab guide](README.md), verify the pinned tools and approval points, and mark evidence from rehearsal as such. No secrets or live sign-ins on screen.

Sources checked December 31, 2026.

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
