# Planning decisions

Settle these before writing settings. Record the answers in the decision sheet at the end.

| Decision | Recommend | Why |
|---|---|---|
| Platform subscriptions | Four: management, connectivity, identity, security | It's the accelerator's recommendation. Its documented minimum is two, for small organizations |
| Management group prefix | A short prefix that isn't already used | Management group IDs can't be renamed, and a clash with an older hierarchy is hard to untangle |
| Networking | `none` until someone needs a hub | The starter file turns on almost everything in two regions, for thousands of dollars a month. See [costs](costs.md) |
| Code platform | Whichever the team already uses, if it passes the checks in [bootstrap](bootstrap.md) | Repo privacy and approvals depend on the plan they pay for |
| Regions | One primary, plus a second only if networking needs it | |
| Log retention and daily cap | Set both on purpose | v2.6.0 defaults to 365 days and no cap |
| Names | Pattern with workload, environment, region | Most Azure resources can't be renamed |
| Tags | A small required set: owner, cost center, environment, workload | The accelerator assigns no tagging policy, so plan one separately |
| Alert emails | A shared mailbox | Two root policies need real addresses |

## One subscription

This works for a lab. It isn't a documented layout, so describe it as an adaptation and show the recommended four alongside it.

- Set management and connectivity to the same ID, and leave identity and security empty.
- Set `move_subscriptions_to_target_management_group: false`. It defaults to true. Then move the subscription under the new root group yourself before running a pipeline, because the pipelines only have access there. The default does that move for you, but we haven't tested it with one subscription in two roles.
- After the first deployment, place the subscription under Landing zones > Online with a pull request (see [pipelines](pipeline.md)), so workloads inherit the landing zone policies. The shared workspace can sit in the same subscription.
- Edit the generated repo before the first deployment. See "Subscription placed in two groups" in [known issues](known-issues.md).

## Existing resources

If the subscription isn't empty, list what's in it first. Moving it applies every inherited policy to those resources. Some policies block changes and others add agents or settings.

## Decision sheet

```markdown
# Landing zone decisions: <name>
- Tenant and subscriptions: <roles, not IDs, if this will be shared>
- Hierarchy: <prefix and groups>
- Subscription placement: <which goes where, and when>
- Regions:
- Networking:
- Names:
- Tags: <tag, and audit, add or require>
- Logging: <retention, cap>
- Policies left out, and why:
- Code platform and approver:
- Expected monthly cost: <per item, with region and date>
- Still to decide:
```
