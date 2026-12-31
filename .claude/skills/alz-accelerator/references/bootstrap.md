# Bootstrap

The bootstrap creates the repos, pipelines, identities and first management group. The pipelines then deploy the platform.

## Before running it

| Check | Azure DevOps | GitHub |
|---|---|---|
| Private code | Private projects are available on the free tier | On a Free organization the bootstrap creates **public** repos, which hold tenant and subscription IDs |
| Approval before deploying | Approval check on the apply service connection. A single approver can approve their own run | Required reviewers on a private repo aren't available on Free, Pro or Team |
| Something to run on | A new organization has no Microsoft-hosted job for private projects until billing is set up. The free job is then granted automatically. Confirm it exists before running the bootstrap, and allow extra time: the first runs can fail until an agent is ready | Hosted runners |
| Right tenant | The organization must be connected to the target tenant | Not applicable |
| Names | The project and main repo need different names | |

The person running it needs Owner on each platform subscription, Owner on the parent management group, and User Access Administrator at the tenant root (`/`). Suggest removing the root role afterwards.

Also confirm that the ALZ module is current. The bootstrap stops if it isn't. An update can be silently skipped when PowerShell doesn't trust its gallery. This accepts the gallery for one command:

```bash
pwsh -NoProfile -Command "Update-PSResource -Name ALZ -TrustRepository"
```

## What it creates in Azure

A resource group with two identities, one for planning and one for applying. An intermediate root management group. A custom what-if role. Owner on that group for the apply identity, and a limited role at the tenant root for both. It also registers about two dozen resource providers. Tell the user this before they start.

## Plan and apply separately

`Deploy-Accelerator` shows a plan and then asks for confirmation. **Pressing Enter means yes**, and it retries a failed apply up to five times. Someone who only wants to look can easily create resources.

1. Warn the user before they run it, and tell them to type `n` at that prompt.
2. For any later change, use Terraform directly in the generated bootstrap folder: `terraform plan -out <file>`, review, then `terraform apply <file>`.
3. Keep the folder with `terraform.tfstate`. It's the record needed to change or remove the bootstrap. Back it up privately.
4. When finished, have the user revoke the token and delete saved plans.

Read a saved plan with `terraform show -json <file>`, and drop the `variables` key before printing anything. Report additions, changes and deletions, then check roles, management groups and subscription placement.

## After it finishes

- **Don't merge to `main` yet.** Any push to `main` starts the delivery pipeline.
- Clone the generated repo, run `preflight.py --repo`, and make changes through a pull request.
- If subscription moves were turned off, move the subscription under the new root group before running a pipeline.
- The first pipeline run skips the what-ifs, because the child management groups don't exist. Its success isn't a preview. See [pipelines](pipeline.md).
