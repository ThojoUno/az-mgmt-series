# Review the generated accelerator inputs

Use the wizard files for the pinned versions, not a copied configuration from another release. The [lab guide](../README.md) covers authentication, preflight and approval.

| File / wizard step | Check before taking the plan |
|---|---|
| `inputs.yaml`: tool and release | `iac_type: bicep`, `bootstrap_module_name: alz_azuredevops`, `starter_module_version: v2.6.0`, `bootstrap_module_version: v7.3.4`; confirm the command and file agree; ALZ PS module 7.1.5 |
| `inputs.yaml`: Azure | `bootstrap_location` set; selected parent correct; `subscription_ids.management` = `subscription_ids.connectivity` in this lab; leave Identity and Security unset; `bootstrap_subscription_id` is that same test subscription |
| `inputs.yaml`: placement | `move_subscriptions_to_target_management_group: false`; no automatic subscription movement in the plan |
| `inputs.yaml`: DevOps | Lab organization and private project; `resource_names.version_control_system_repository` differs from `azure_devops_project_name`; `use_self_hosted_agents: false` and `use_private_networking: false`; name `apply_approvers` |
| `platform-landing-zone.yaml`: region and names | `starter_locations` is a one-element list of the chosen valid region (no `<region-#>` remaining); intermediate-root ID/prefix agrees with the intended hierarchy; logging prefix reviewed |
| `platform-landing-zone.yaml`: networking | `network_type: none` for the lab; verify generated deployment steps are consistent in episode 4 |
| Commands and plan | `auto_approve` is not enabled in any source; stop at `n` on the initial plan; review assignments and registrations, distinct roles/identities, and what will be created in the organization |

**Checks after approved bootstrap:** record plan/apply service connection names, approver, intermediate root scope, project/repo and pipeline names, and whether the hosted job is ready. Move no subscription until episode 4.
