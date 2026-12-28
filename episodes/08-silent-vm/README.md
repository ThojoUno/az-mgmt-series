# Episode 8: Why is my VM not reporting?

- [script.md](script.md): full script with screen directions
- [lab/](lab): four VMs, each with a different fault, in Bicep
- [lab/check-vm.sh](lab/check-vm.sh): finds the first broken link for one VM. It works on your own Linux VMs too
- [queries/demo.kql](queries/demo.kql): queries used on screen
- [media/](media): diagrams as SVG sources and PNG exports, and the thumbnail
- [description.md](description.md): video description, ready to paste

**Status:** the templates compile, and the scripts pass a dry run against stand-ins for the Azure CLI and the VM. Nothing here has been validated against Azure or deployed yet.

## The method

Check these in order, and stop at the first one that fails. Each step depends on the one before it.

| # | Question | How to check | Usual fix |
|---|---|---|---|
| 0 | Is it silent, or just missing one kind of data? | Look for a heartbeat. If there is one, skip to step 5 | |
| 1 | Is the agent there and running? | VM is on, the extension says Succeeded, the service is active | Start the VM or reinstall the agent |
| 2 | Can it sign in? | The identity named in the extension's settings is assigned to the VM | Assign that identity |
| 3 | Does it have a rule? | The VM has a data collection rule association | Associate a rule |
| 4 | Can it reach Azure Monitor? | Outbound 443 to the control and ingestion endpoints, tested from the VM | Allow the `AzureMonitor` service tag |
| 5 | Does the rule collect what you expect? | Compare the rule's data sources with the data you're missing | Add a rule that collects it |

## Before you start

- You need Contributor on a test subscription, with 8 free vCPUs for the Basv2 VM family in your region.
- **It costs money while it runs:** four small VMs, a NAT gateway, a public IP address and a little log data. Delete it the same day.
- Use Bash, with the Azure CLI signed in to your test tenant. Run everything from this folder, in one terminal.

Check the tenant and subscription first:

```bash
az account show --query "{tenant: tenantId, subscription: name}" --output table
```

## Run the lab

1. Set a throwaway password. You never need to type it again:

   ```bash
   export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
   ```

2. Preview the lab, then deploy it. The faults are listed at the top of `lab/modules/lab.bicep`, so don't open it if you want to find them yourself:

   ```bash
   az deployment sub what-if --name ep08 --location eastus --parameters lab/main.bicepparam
   ```

   ```bash
   az deployment sub create --name ep08 --location eastus --parameters lab/main.bicepparam
   ```

3. Wait 10 minutes, then send the same two messages from every VM, one from the application and one from the operating system:

   ```bash
   for i in 1 2 3 4; do
     az vm run-command invoke -g rg-ep08-silent-vm -n vm-ep08-$i --command-id RunShellScript --scripts "logger -p user.err 'EP08 hello from the app'; logger -p daemon.err 'Lab system message'" --output none
   done
   ```

4. Wait 5 minutes, then run the first two queries in `queries/demo.kql` in the `log-ep08` workspace. Expect three silent VMs, one with a heartbeat, and no application messages at all.

5. Check each VM:

   ```bash
   ./lab/check-vm.sh rg-ep08-silent-vm vm-ep08-1
   ```

   ```bash
   ./lab/check-vm.sh rg-ep08-silent-vm vm-ep08-2
   ```

   ```bash
   ./lab/check-vm.sh rg-ep08-silent-vm vm-ep08-3
   ```

   ```bash
   ./lab/check-vm.sh rg-ep08-silent-vm vm-ep08-4
   ```

## Fix the VMs

The `association create` command uses the `monitor-control-service` CLI extension. The CLI offers to install it the first time.

1. **vm-ep08-1:** give the VM the identity its agent asks for. This keeps the identity it already has:

   ```bash
   az vm identity assign -g rg-ep08-silent-vm -n vm-ep08-1 --identities "$(az identity show -g rg-ep08-silent-vm -n id-ep08-agent --query id --output tsv)"
   ```

2. **vm-ep08-2:** associate the application rule:

   ```bash
   RG_ID="$(az group show -n rg-ep08-silent-vm --query id --output tsv)"
   APP_RULE="$RG_ID/providers/Microsoft.Insights/dataCollectionRules/dcr-ep08-app-logs"
   az monitor data-collection rule association create --name dcra-app-logs --rule-id "$APP_RULE" --resource "$RG_ID/providers/Microsoft.Compute/virtualMachines/vm-ep08-2"
   ```

3. **vm-ep08-3:** remove the rule that blocks Azure Monitor:

   ```bash
   az network nsg rule delete -g rg-ep08-silent-vm --nsg-name nsg-ep08-blocked -n DenyAzureMonitor
   ```

4. **vm-ep08-4:** add the application rule next to the one it has. Run this in the same terminal as step 2:

   ```bash
   az monitor data-collection rule association create --name dcra-app-logs --rule-id "$APP_RULE" --resource "$RG_ID/providers/Microsoft.Compute/virtualMachines/vm-ep08-4"
   ```

5. Restart the agents so they don't wait for their next check:

   ```bash
   for i in 1 2 3 4; do
     az vm run-command invoke -g rg-ep08-silent-vm -n vm-ep08-$i --command-id RunShellScript --scripts "systemctl restart azuremonitoragent" --output none
   done
   ```

6. Wait 5 minutes, send the messages again with step 3 of [Run the lab](#run-the-lab), and repeat the queries. Expect four heartbeats and a message from every VM.

## On a Windows VM

`check-vm.sh` runs the agent, identity and rule checks for Windows too. For the rest, look inside the VM:

| Check | Where to look |
|---|---|
| Is the agent running? | The `MonAgentCore.exe` process in Task Manager |
| Did it download its rules? | `C:\WindowsAzure\Resources\AMADataStore.<vm-name>\mcs\configchunks`. Empty or missing means no |
| Can it reach Azure Monitor? | `Test-NetConnection <region>.handler.control.monitor.azure.com -Port 443`, then the same for `<workspace-id>.ods.opinsights.azure.com` |
| Why did it fail? | `C:\WindowsAzure\Resources\AMADataStore.<vm-name>\Tables\MAEventTable.tsf` |

A connection test can pass while a firewall that inspects HTTPS still breaks the agent. Exclude the Azure Monitor endpoints from inspection.

## Clean up

```bash
az group delete --name rg-ep08-silent-vm
```

Everything in the lab is in that resource group. This should then print `false`:

```bash
az group exists --name rg-ep08-silent-vm
```
