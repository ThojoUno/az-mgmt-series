# Policy evidence and tag proof

An assignment can be inherited but excluded for a workload, can apply but not enforce, and can enforce without an evaluation result having arrived yet. Capture each of those states separately.[13][14][15]

## Inspect the effective subscription assignments

Run from an already authenticated, isolated lab CLI profile. Verify the Azure context first. For Azure public cloud, the Policy Assignments API can return assignments applicable to the subscription including ancestor scopes. The encoded `$filter=atScope()` excludes assignments on descendant objects. Follow `nextLink` with another read-only call if present. Use Policy > Assignments and Compliance at the actual workload RG to check its direct assignments, exemptions, parameters, and applicability as well.[22]

```bash
: "${LAB_AZURE_CONFIG_DIR:?Set the dedicated CLI profile}"
: "${LAB_SUBSCRIPTION:?Set the lab subscription}"
AZURE_CONFIG_DIR="$LAB_AZURE_CONFIG_DIR" az account show \
  --subscription "$LAB_SUBSCRIPTION" --query '{tenant:tenantId,subscription:id}' --output json
# Stop unless both values match the approved lab.

AZURE_CONFIG_DIR="$LAB_AZURE_CONFIG_DIR" az rest --subscription "$LAB_SUBSCRIPTION" --method get \
  --url "https://management.azure.com/subscriptions/${LAB_SUBSCRIPTION}/providers/Microsoft.Authorization/policyAssignments?api-version=2024-04-01&%24filter=atScope%28%29" \
  --query '{assignments:value[].{id:id,name:name,scope:properties.scope,definition:properties.policyDefinitionId,mode:properties.enforcementMode,excludedScopes:properties.notScopes},nextLink:nextLink}' \
  --output json
```

| Evidence to record | Observed / pending |
|---|---|
| Online placement; effective `Deploy-VM-Monitoring` assignment ID, scope, enforcement and initiative-member effects | |
| VM monitoring parameters match the existing workspace, agent identity, and baseline DCRs | |
| Effective `Enable-AUM-CheckUpdates` assignment ID, scope and configured effect | |
| Relevant NSG, backup, DDoS, Defender, and Service Health assignment status and resulting decision | |
| Exclusions, exemptions, overrides or pending evaluation that affect the workload | |

Use those findings to complete the [platform handoff](../../../docs/platform-handoff.md). Do not create a new assignment to make these rows look complete.

## Show one tag requirement

This is an **expected** test, not an execution record. If the chosen required tag is already covered, write “existing control reused,” give its source scope, and skip the steps that add an assignment. Do not touch logging or the bootstrap RG.

| Stage | What to do | Expected proof |
|---|---|---|
| Scope and preview | Agree to the disposable RG and resource names. Review existing effective policies and choose one missing tag. Preview the change with the built-in at that RG only; get approval before assigning. | One tag requirement only; no baseline policy changed |
| `DoNotEnforce` | After the approved assignment is visible, create an otherwise valid untagged standalone NSG called `nsg-ep05-audit` in the isolated RG. Do not associate it to a subnet or enable flow logging. Wait for evaluation and inspect Compliance for this assignment. | Create isn't denied by this assignment; once evaluated, the missing tag is reported (pending isn't success) |
| Approved `Default` | Review trial impact; get approval, then enable enforcement. Once the setting has propagated, attempt a new standalone NSG `nsg-ep05-proof` with the same settings and no `Workload` tag. | Policy denial identifies `ep05-require-workload`. If permitted, check propagation, target scope, tag injection and assignment effect before trying again; record any resources created |
| Tagged proof | Retry with `Workload=policy-demo` and otherwise identical settings. If another policy denied either request, read its assignment ID and resolve that separately. | Tagged request succeeds; compare the actual resource's tags and record the result and timestamp |
| Cleanup | Review and approve the list of test objects. Delete only the demo assignment if created and the disposable NSGs/RG if owned by this lab. | Inherited policies remain; logging and later workload scopes are untouched |

A what-if can help review the intended change, but in the [rehearsal](../../../.claude/skills/alz-accelerator/references/known-issues.md#a-what-if-shows-tags-being-removed-observed) it did not show tags added by policy. Verify the denied request and the actual tags after deployment.[9]

## Sources

[9] https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deploy-what-if — Bicep what-if

[13] https://learn.microsoft.com/en-us/azure/governance/policy/overview — Azure Policy overview

[14] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure — Policy assignment properties

[15] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/exemption-structure — Policy exemption structure

[22] https://learn.microsoft.com/en-us/rest/api/policy-authorization/policy-assignments/list?view=rest-policy-authorization-2024-04-01 — Policy assignment REST API
