# Deployment evidence: build, preview, verify

Use this alongside the [episode 4 guide](../README.md). A successful merge, stack run, resource lookup and data query are different checks.

## Preview the first PR

From the generated repo checkout at the PR revision, compile the changed templates and matching `.bicepparam` files. In the pinned layout these include the intermediate root and logging parameters; prefer paths present in your generated repo. Use a current Bicep CLI for the pinned templates.[9]

```bash
bicep build-params templates/core/governance/mgmt-groups/int-root/main.bicepparam --stdout
bicep build-params templates/core/logging/main.bicepparam --stdout
```

Example read-only preview commands after verifying lab context and the intermediate root's existence. Set `LAB_AZURE_CONFIG_DIR`, `LAB_SUBSCRIPTION`, `ALZ_INTERMEDIATE_ROOT` and `PLATFORM_LOCATION` from your lab. `ALZ_INTERMEDIATE_ROOT` is the management group's name/ID segment. Use the generated CI log to confirm the proper scope and actual parameter file for each step; only run previews for existing scopes. The logging entry point in the pinned layout targets the management subscription.[9][29]

```bash
: "${LAB_AZURE_CONFIG_DIR:?Set the dedicated CLI profile}"
: "${LAB_SUBSCRIPTION:?Set the lab subscription}"
: "${ALZ_INTERMEDIATE_ROOT:?Set the intermediate root}"
: "${PLATFORM_LOCATION:?Set the deployment location}"
AZURE_CONFIG_DIR="$LAB_AZURE_CONFIG_DIR" az account show \
  --subscription "$LAB_SUBSCRIPTION" --query '{tenant:tenantId,subscription:id}' --output json
# Stop unless both values match the approved lab.

AZURE_CONFIG_DIR="$LAB_AZURE_CONFIG_DIR" az deployment mg what-if \
  --subscription "$LAB_SUBSCRIPTION" --management-group-id "$ALZ_INTERMEDIATE_ROOT" \
  --location "$PLATFORM_LOCATION" \
  --parameters templates/core/governance/mgmt-groups/int-root/main.bicepparam
AZURE_CONFIG_DIR="$LAB_AZURE_CONFIG_DIR" az deployment sub what-if \
  --subscription "$LAB_SUBSCRIPTION" --location "$PLATFORM_LOCATION" \
  --parameters templates/core/logging/main.bicepparam
```

Record the PR revision, what was created/modified/deleted in the preview and what could not resolve. Child-scope policy, RBAC, and downstream effects may not be previewable on the first run. The [repo pipeline reference](../../../.claude/skills/alz-accelerator/references/pipeline.md) covers later what-if noise and stack removal risks.

## Verify the deployed resources

After first delivery, capture the following from the actual lab. In Azure portal, start in the lab subscription and logging resource group, not at the corresponding Bicep parameter. Use **JSON View** on the resource overview where helpful. Don't use the worksheet's expected values as results.

| Evidence to capture | Look for |
|---|---|
| Management groups | Intermediate root and generated child groups; temporary parent is the root, with no lab subscription sitting in a platform child |
| Logging resource group and workspace | Workspace **resource ID** (not workspace/customer GUID), region, retention, daily cap and resource group match the planned values |
| Agent user-assigned managed identity | Its Azure resource ID and type match the generated monitoring assignment parameters; it is neither of the bootstrap identities |
| VM Insights and Change Tracking DCRs | Actual resource IDs, region and Log Analytics destinations; compare workspace resource IDs with the deployed workspace |
| Defender for SQL DCR | Actual resource ID, region, data flows and destination as defined by the generated template; do not assume every rule uses the same type of destination |
| Monitoring assignment | Inspect the initiative parameters and matching references in the generated landing-zone parameters. Check the identity, DCR and workspace references against the actual resources |
| After separate Online PR | The subscription's parent is Online; inherited monitoring and assessment assignments are effective for the lab scope. If the selected baseline configures subscription Activity Log export, open **Monitor > Activity log > Export Activity Logs** and verify its diagnostic setting targets the shared workspace. Record pending evaluation/settings instead of claiming success |

For a second view, use the same confirmed CLI profile to list the logging group's resources. `LOGGING_RG` comes from the first delivery, not the example naming convention.

```bash
: "${LOGGING_RG:?Set the deployed logging resource group}"
AZURE_CONFIG_DIR="$LAB_AZURE_CONFIG_DIR" az resource list \
  --subscription "$LAB_SUBSCRIPTION" --resource-group "$LOGGING_RG" \
  --query '[].{name:name,type:type,region:location,id:id}' --output table
```

For each DCR, open **Data sources** and **Destinations** or JSON View; existence alone doesn't prove where a VM sends data.[12] The evidence here isn't a VM ingestion test. Episode 6 checks the baseline and uses these resources rather than recreating them.

## Sources

[9] https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deploy-what-if — Bicep what-if

[12] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview — Data collection rules

[29] https://github.com/Azure/alz-bicep-accelerator/tree/v2.6.0 — Bicep starter release v2.6.0
