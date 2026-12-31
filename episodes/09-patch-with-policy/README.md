# Episode 9: Patch every VM with policy

- [script.md](script.md): full script with screen directions
- [description.md](description.md): video description, ready to paste
- [lab/](lab): the VMs, and settings for the [Azure Update Manager accelerator](../../accelerators/azure-update-manager/README.md)
- [queries/](queries): coverage and patch run queries for Azure Resource Graph
- [media/](media): diagrams as SVG sources and PNG exports, and the thumbnail

**Status:** the templates compile. Nothing here has been validated against Azure or deployed yet.

## Before you start

- You need **Owner** on a test subscription, because the lab creates role assignments. You also need 8 free vCPUs for the Basv2 VM family in your region.
- **It costs money while it runs:** four small VMs, a NAT gateway, a public IP address and two alert rules. Update Manager itself is free for Azure VMs. Delete the lab the same day.
- **It patches and can reboot machines.** Only VMs with a `PatchRing` tag of `ep09-dev`, `ep09-prod` or `ep09-demo` are included. Don't put those tags on anything else, and don't remove `machineTags` from the rings.
- Use Bash, with Azure CLI 2.72 or later signed in to your test tenant. Azure Cloud Shell works. Run everything from this folder, in one terminal.
- Allow about five hours for the patch run, and up to seven more for the alert.

Check the tenant and subscription first:

```bash
az account show --query "{tenant: tenantId, subscription: name}" --output table
```

These should all print `Registered`:

```bash
for p in Compute Network Maintenance Insights ManagedIdentity PolicyInsights; do az provider show --namespace Microsoft.$p --query registrationState --output tsv; done
```

## 1. Create the existing machines

1. Set a throwaway password. You never need to type it again:

   ```bash
   export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
   ```

2. Pick an older Windows image, so there's something to install. Choose one from two or three months ago:

   ```bash
   az vm image list --location eastus --publisher MicrosoftWindowsServer --offer WindowsServer --sku 2022-datacenter-g2 --all --query "[?sku=='2022-datacenter-g2'].version" --output tsv
   ```

   ```bash
   export WINDOWS_IMAGE_VERSION="<version from the list>"
   ```

3. Preview, then deploy:

   ```bash
   az deployment sub what-if --name ep09-vms --location eastus --parameters lab/main.bicepparam
   ```

   ```bash
   az deployment sub create --name ep09-vms --location eastus --parameters lab/main.bicepparam
   ```

## 2. Deploy the rings without enforcing them

1. Set your alert address, and a start time for the demo ring three hours from now:

   ```bash
   export ALERT_EMAIL="<your address>"
   export DEMO_START="$(date -u -d '+3 hours' '+%Y-%m-%d %H:%M')"
   echo "$DEMO_START UTC"
   ```

2. Check that `startDateTime` for the dev and prod rings in `lab/patching.bicepparam` is still in the future. Then preview and deploy:

   ```bash
   az deployment sub what-if --name ep09-patching --location eastus --parameters lab/patching.bicepparam
   ```

   ```bash
   az deployment sub create --name ep09-patching --location eastus --parameters lab/patching.bicepparam
   ```

3. Ask policy to check the VMs. This can take several minutes:

   ```bash
   az policy state trigger-scan --resource-group rg-ep09-patching
   ```

4. In the portal, open **Policy > Compliance** and look at each `Patch ring ep09-...` assignment. `vm-ep09-win` should be non-compliant with the demo ring and `vm-ep09-app` with the dev ring. `vm-ep09-untagged` shouldn't appear in any of them.

> `DoNotEnforce` stops policy from acting by itself. It **doesn't** stop remediation tasks. If you start one now, it changes the machines.

## 3. Turn it on

1. Preview and deploy again, this time with enforcement on:

   ```bash
   az deployment sub what-if --name ep09-patching --location eastus --parameters lab/patching.bicepparam --parameters policyEnforcementMode=Default
   ```

   ```bash
   az deployment sub create --name ep09-patching --location eastus --parameters lab/patching.bicepparam --parameters policyEnforcementMode=Default
   ```

2. Attach the machines that already existed. Finish this at least 30 minutes before `DEMO_START`:

   ```bash
   for ring in ep09-demo ep09-dev; do
     az policy remediation create --name "$ring-first" --policy-assignment "aum-ring-$ring" --resource-discovery-mode ReEvaluateCompliance --output table
   done
   ```

3. Create a new VM. Its template says nothing about patching, except for its ring tag:

   ```bash
   az deployment group create --name ep09-new --resource-group rg-ep09-patching --parameters lab/new-vm.bicepparam
   ```

4. After about 20 minutes, run `queries/coverage.kql` in **Azure Resource Graph Explorer**. Expect three scheduled VMs, and `vm-ep09-untagged` with no schedule.

## 4. Look at the patch run

Leave `vm-ep09-win` running. The window opens at `DEMO_START` and lasts three hours. Then run the first query in `queries/runs.kql`. You can also find the run in **Azure Update Manager > History**.

## 5. Break it

1. Damage the package list on `vm-ep09-app`, so that it can't look for updates:

   ```bash
   az vm run-command invoke -g rg-ep09-patching -n vm-ep09-app --command-id RunShellScript --scripts "echo 'deb this-is-broken' > /etc/apt/sources.list.d/broken.list"
   ```

2. Ask for an assessment, which should fail:

   ```bash
   az vm assess-patches -g rg-ep09-patching -n vm-ep09-app
   ```

3. Check the second query in `queries/runs.kql`. The alert rules run every 6 hours, so the email can take that long.

4. Repair it, and assess again:

   ```bash
   az vm run-command invoke -g rg-ep09-patching -n vm-ep09-app --command-id RunShellScript --scripts "rm /etc/apt/sources.list.d/broken.list"
   ```

   ```bash
   az vm assess-patches -g rg-ep09-patching -n vm-ep09-app
   ```

## If something doesn't happen

| What you see | Look at |
|---|---|
| A VM has no schedule | Its `PatchRing` tag. Matching is case sensitive. If the tag is right and the VM is older than the assignment, remediate it |
| A VM has a schedule but wasn't patched | Was it running at least 15 minutes before the window? Is its patch mode `AutomaticByPlatform`? |
| The run finished with nothing installed | The image was already up to date. Use an older `WINDOWS_IMAGE_VERSION` |
| Remediation failed | **Policy > Remediation** > the task > the resource > **Related events** |

## Clean up

Remove the subscription roles **before** the policy assignments. Each ring's identity has Contributor on the whole subscription, and the alert identity has Reader.

1. Collect the four identities. This should print `4`. If it doesn't, stop and find out why:

   ```bash
   SUB_SCOPE="/subscriptions/$(az account show --query id --output tsv)"
   IDS="$(az policy assignment list --query "[?starts_with(name, 'aum-ring-ep09-')].identity.principalId" --output tsv)
   $(az identity show --resource-group rg-aum-lab --name id-aum-lab-alerts --query principalId --output tsv)"
   echo "$IDS" | grep -c .
   ```

2. Remove their roles:

   ```bash
   for id in $IDS; do az role assignment delete --assignee-object-id "$id" --scope "$SUB_SCOPE"; done
   ```

3. Check that the roles are gone. This should print nothing:

   ```bash
   for id in $IDS; do az role assignment list --assignee-object-id "$id" --scope "$SUB_SCOPE" --query "[].roleDefinitionName" --output tsv; done
   ```

4. Delete the policy assignments:

   ```bash
   for ring in dev prod demo; do az policy assignment delete --name "aum-ring-ep09-$ring" --scope "$SUB_SCOPE"; done
   ```

5. Delete the VMs, then the schedules and alerts:

   ```bash
   az group delete --name rg-ep09-patching
   ```

   ```bash
   az group delete --name rg-aum-lab
   ```

6. Check that no assignments are left. This should print nothing:

   ```bash
   az policy assignment list --query "[?starts_with(name, 'aum-ring-ep09-')].name" --output tsv
   ```

## Use it for real

- Deploy the [accelerator](../../accelerators/azure-update-manager/README.md) at a management group. It runs the module from this lab for each subscription you list.
- Azure landing zones already turn on the daily assessment, with the `Enable-AUM-CheckUpdates` assignment. This lab doesn't, so it asks for assessments by hand.
- East of about UTC+6, don't start the dev ring at midnight with `Offset1`. That's before Microsoft releases the updates. Use `Offset2`, or start later in the day.
- Arc servers join the same way, but this lab doesn't include one. Update Manager charges for some of them.
