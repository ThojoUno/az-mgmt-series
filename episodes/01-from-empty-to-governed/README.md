# Episode 1: From empty to governed

Create one plain VM and watch the landing zone add guardrails, monitoring, patching and alerts.

- [script.md](script.md): full script with screen directions
- [lab/](lab): the demo VM and a network rule that should be refused

> **Not yet deployed.** The code compiles, but the results below haven't been confirmed in a real environment.

## Before you start

This lab shows a finished platform, so it only works once you have one. You need:

| What | From |
|---|---|
| An Azure landing zone, and a test subscription under **Landing zones** | Episodes 2 to 5 |
| `Deploy-VM-Monitoring` assigned and enforced, with a real data collection rule and identity | Episode 7 |
| A `dev` patch ring that matches the tag `UpdateRing: dev`, with enforcement set to `Default` | Episode 9 |
| Azure Monitor Baseline Alerts, with an email address that receives them | Episode 10 |

You also need Owner on the test subscription, the Azure CLI and Bicep.

Three things to know first:

- **It costs money while it runs:** a VM, a disk, a NAT gateway and log data. Delete it the same day.
- **DDoS policy:** the landing zone assigns `Enable-DDoS-VNET`. If your platform has no DDoS plan, turn that assignment off, or the virtual network may fail to deploy.
- **Backup policy:** the landing zone also assigns `Deploy-VM-Backup`, which creates a Recovery Services vault next to the VM. A vault with backup data can't be deleted until 14 days after you delete the backups, so step 3 exempts this lab.

## Run the lab

1. Check that you're in the right subscription:

   ```bash
   az account show --query "{name:name, tenant:tenantDefaultDomain}" -o table
   ```

2. Set a throwaway password and create the resource group. Use the region your patch ring is in:

   ```bash
   export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
   az group create --name rg-ep01-demo --location eastus
   ```

3. Exempt the lab from the backup policy. Use the full ID of the `Deploy-VM-Backup` assignment:

   ```bash
   az policy exemption create --name ep01-no-backup --resource-group rg-ep01-demo --exemption-category Waiver --policy-assignment "/providers/Microsoft.Management/managementGroups/<landing-zones-mg-id>/providers/Microsoft.Authorization/policyAssignments/Deploy-VM-Backup"
   ```

4. Preview, then deploy the VM:

   ```bash
   az deployment sub what-if --name ep01 --location eastus --parameters lab/main.bicepparam
   az deployment sub create --name ep01 --location eastus --parameters lab/main.bicepparam
   ```

5. While policy waits its ten minutes, try to open RDP to the internet:

   ```bash
   az deployment group create --name ep01-blocked --resource-group rg-ep01-demo --template-file lab/blocked-rule.bicep
   ```

   **You want this to fail** with `RequestDisallowedByPolicy`. If it succeeds, the policy isn't working. Delete the rule:

   ```bash
   az network nsg delete --resource-group rg-ep01-demo --name nsg-ep01-blocked
   ```

6. After about 20 to 30 minutes, see what the VM has gained. That wait is an estimate:

   ```bash
   VM_ID=$(az vm show -g rg-ep01-demo -n vm-ep01-app --query id -o tsv)
   az vm extension list -g rg-ep01-demo --vm-name vm-ep01-app --query "[].name" -o tsv
   az rest --method get --url "https://management.azure.com$VM_ID/providers/Microsoft.Insights/dataCollectionRuleAssociations?api-version=2024-03-11" --query "value[].name"
   az rest --method get --url "https://management.azure.com$VM_ID/providers/Microsoft.Maintenance/configurationAssignments?api-version=2023-04-01" --query "value[].name"
   ```

7. Check that it's reporting. Run this in the platform's Log Analytics workspace:

   ```kusto
   Heartbeat
   | where Computer startswith "ep01-app"
   | summarize LastSeen = max(TimeGenerated) by Computer
   ```

8. Stop the VM and wait for the email. The default alert needs more than ten minutes of silence and checks every five:

   ```bash
   az vm deallocate -g rg-ep01-demo -n vm-ep01-app
   ```

9. Clean up:

   ```bash
   az group delete --name rg-ep01-demo
   ```

## If something doesn't appear

| Missing | Check first |
|---|---|
| Agent or rule association | Is `Deploy-VM-Monitoring` enforced, and does its identity have its roles? |
| Patch schedule | Is the ring's enforcement `Default`? Tags are case sensitive: `UpdateRing`, `dev` |
| Alert | Did the VM ever send a heartbeat? Does it have a `MonitorDisable` tag? Baseline Alerts skips some values of that tag |
