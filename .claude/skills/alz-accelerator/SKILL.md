---
name: alz-accelerator
description: Plan, configure, check and safely deploy the Azure Landing Zones (ALZ) Bicep accelerator, including its Azure DevOps or GitHub bootstrap. Use this skill whenever someone mentions Azure landing zones, the ALZ accelerator, Deploy-Accelerator, alz-bicep-accelerator, platform landing zone settings, inputs.yaml or platform-landing-zone.yaml, management group hierarchy setup, running ALZ with one subscription, or errors from the ALZ bootstrap or its pipelines, even if they only say "set up my Azure foundation" or paste an error. Not for ordinary Bicep templates or for the Terraform version of the accelerator.
---

# ALZ accelerator

Help someone get from decisions to a working Azure landing zone without surprise costs, exposed IDs or an accidental subscription move. The accelerator's own docs explain every option. This skill adds what they don't make obvious: safe order, checks and problems found in real use.

Tested with accelerator v2.6.0, bootstrap v7.3.4 and ALZ PowerShell module 7.1.5 in December 2026, from the bootstrap through an Azure DevOps pipeline deployment. If the user has other versions, say so and check the current source before relying on a version-specific finding.

## Why the safety steps matter

This work changes the whole tenant. Management groups, inherited policy and tenant-level roles affect resources the user may have forgotten about. So:

- **Confirm the tenant first.** Run `az account show` and have the user confirm the tenant and subscription. People often have several logins, and the wrong one may belong to an employer or customer.
- **Preview, show, then ask.** Run a plan or what-if, explain it, and get a clear yes before anything is created, changed, registered or deleted. A yes covers that step only.
- **Leave tokens to the user.** They type a token at a hidden prompt. Don't ask for it in chat, write it to a file or print a plan's variables. A saved Terraform plan can contain it.
- **Keep IDs private.** Real tenant and subscription IDs belong in private repos and ignored files.
- **Separate tested from expected.** Compiling isn't a what-if, and a what-if isn't a deployment. Say which one happened.

## Workflow

Start at the step the user is on. If they paste an error, go straight to [known issues](references/known-issues.md).

### 1. Plan

Read [decisions](references/decisions.md) and [costs](references/costs.md). Settle the choices that are hard to change later, then give the user a one-page decision sheet. Ask only about what you can't work out; recommend a default for the rest.

Put numbers on cost. "Networking costs money" doesn't help anyone decide, but a monthly figure per item does. Look up current prices for the user's region, and say that they're list prices.

### 2. Configure

Turn the sheet into `inputs.yaml` and `platform-landing-zone.yaml`, starting from the accelerator's current example files, because setting names change between versions. For the bootstrap, read [bootstrap](references/bootstrap.md).

### 3. Check

Run the checker on every settings file you write or are given, including a draft with placeholders, and report the result. It catches mistakes that are easy to miss by reading. It reads local files only and never contacts Azure:

```bash
python3 <skill folder>/scripts/preflight.py --config <config folder> --draft   # placeholders are listed, not failed
python3 <skill folder>/scripts/preflight.py --config <config folder>           # ready to use
python3 <skill folder>/scripts/preflight.py --repo <clone of the generated repo>
```

Use `--config` before the bootstrap and `--repo` before the first deployment. The second check matters because the bootstrap generates files that can move a subscription even when the settings looked fine.

Fix each `FAIL`. Explain each `WARN` and let the user decide. A clean result only means that none of the known problems were found.

### 4. Preview

Compile every parameter file, then run what-ifs. Report what is created, changed and deleted, and name what the what-if couldn't evaluate. Child management groups that don't exist yet can't be previewed, and policy effects never appear in a what-if.

Don't count a green pipeline check as a preview without reading its log: the first run skips the what-ifs. Later runs list hundreds of unchanged policies as modified. [Pipelines](references/pipeline.md) explains how to read both.

### 5. Deploy

Ask first. Deploy the root, then the other groups and logging, then role assignments. **Place subscriptions last**, so the workspace and identities exist before the policies that use them apply. Stop at the first failure and read the error before retrying: a retry won't fix a naming problem or a missing role. The exception is a permission error on a management group the same run just created, which the pipeline's own retries can clear.

For a pipeline deployment, read [pipelines](references/pipeline.md) first. Merging starts it, and approving it is the user's decision.

**Cleaning up is a deployment too.** Never suggest `Remove-PlatformLandingZone` without the warning in [known issues](references/known-issues.md): by default it deletes every resource group in the subscriptions it processes.

### 6. Verify

Read [verify](references/verify.md). A successful deployment doesn't prove that policy works, so test with a new VM if the user agrees to the cost.

## How to report back

Lead with whether it's safe to continue. Then give what will change, what it costs, what wasn't checked, and the one decision you need. Keep raw logs out unless asked.

Link the sources behind claims that affect a decision, so the user can check them. [Sources](references/sources.md) lists the main ones. This skill is a set of findings, not the authority: where it and Microsoft's current docs disagree, say so and prefer the docs.
