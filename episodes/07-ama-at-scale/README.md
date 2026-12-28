# Episode 7: AMA at scale with policy, identity and remediation

- [script.md](script.md): full script with screen directions
- [lab/](lab): the demo environment in Bicep, and the remediation script
- [queries/demo.kql](queries/demo.kql): Log Analytics queries used on screen
- [queries/coverage.kql](queries/coverage.kql): Resource Graph queries that find gaps
- [media/](media): diagrams and thumbnail, as SVG sources and PNG exports
- [description.md](description.md): video description, ready to paste

**Status:** the templates compile and the remediation script passes a dry run against a stand-in for the Azure CLI. Nothing here has been validated against Azure or deployed yet.

## What you build

One older Windows VM, then three policy assignments, then one new Linux VM. Policy sets up the new VM by itself. The older VM waits until you remediate it.

| File | Deploys |
|---|---|
| `lab/main.bicep` | Workspace, three rules, network, two managed identities and the policy identity's roles |
| `lab/vm.bicep` | One VM with no identity, agent or rule. You run it twice |
| `lab/policy.bicep` | Three policy assignments, scoped to the lab resource group only |
| `lab/remediate.sh` | Remediation tasks for the older VM, in order |

The VMs have their own template so that adding the second one doesn't update the first. An update counts as a change, and policy acts on changes.

## Before you start

- You need Owner on a test subscription, because the lab creates role assignments. The policy identity gets five roles on the **whole subscription**: Reader, Virtual Machine Contributor, Managed Identity Operator, Monitoring Contributor and Log Analytics Contributor. The cleanup steps remove them.
- **It costs money while it runs:** two small VMs, a NAT gateway, a public IP address and a little log data. Delete it the same day.
- Allow about two hours. Most of that is waiting for policy.
- Use Bash, with Azure CLI 2.72 or later signed in to your test tenant. Older versions can't run the cleanup commands. Run everything from this folder, in one terminal.

Check the tenant and subscription first:

```bash
az account show --query "{tenant: tenantId, subscription: name}" --output table
```

Check that these providers are registered. Registering one changes the subscription, so do it on purpose:

```bash
for p in Microsoft.PolicyInsights Microsoft.Insights Microsoft.OperationalInsights Microsoft.ManagedIdentity Microsoft.Compute Microsoft.Network; do
  az provider show --namespace $p --query "{provider: namespace, state: registrationState}" --output tsv
done
```

## Run the lab

1. Set a throwaway password. You never need to type it again:

   ```bash
   export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
   ```

2. Preview the foundation, then deploy it:

   ```bash
   az deployment sub what-if --name ep07 --location eastus --parameters lab/main.bicepparam
   ```

   ```bash
   az deployment sub create --name ep07 --location eastus --parameters lab/main.bicepparam
   ```

3. Create the older VM. There's no policy yet, so nothing happens to it:

   ```bash
   VM_NAME=vm-ep07-old OS_TYPE=Windows az deployment group create --name ep07-old --resource-group rg-ep07-ama-policy --parameters lab/vm.bicepparam
   ```

4. Preview the policy assignments, then deploy them:

   ```bash
   az deployment group what-if --name ep07-policy --resource-group rg-ep07-ama-policy --template-file lab/policy.bicep
   ```

   ```bash
   az deployment group create --name ep07-policy --resource-group rg-ep07-ama-policy --template-file lab/policy.bicep
   ```

   **Wait 15 minutes.** Microsoft says a new assignment takes about five minutes to apply. A VM created too early is treated like the older one.

5. Create the new VM:

   ```bash
   VM_NAME=vm-ep07-new OS_TYPE=Linux az deployment group create --name ep07-new --resource-group rg-ep07-ama-policy --parameters lab/vm.bicepparam
   ```

6. Wait about 30 minutes. Then run the first query in `queries/coverage.kql`. Expect the new VM to have an identity, an agent and two rules. Expect the older VM to have none of them.

7. Remediate the older VM. The script runs four tasks and waits for each one:

   ```bash
   ./lab/remediate.sh
   ```

8. Create test events, then run `queries/demo.kql` in the `log-ep07` workspace:

   ```bash
   az vm run-command invoke -g rg-ep07-ama-policy -n vm-ep07-old --command-id RunPowerShellScript --scripts "eventcreate /L APPLICATION /SO EP07 /T ERROR /ID 100 /D 'EP07 hello from Windows'"
   ```

   ```bash
   az vm run-command invoke -g rg-ep07-ama-policy -n vm-ep07-new --command-id RunShellScript --scripts "logger -p user.err 'EP07 hello from Linux'"
   ```

## If something doesn't happen

| What you see | Look at |
|---|---|
| The new VM has nothing after an hour | Was it created before the assignments applied? If so, remediate it like the older VM |
| A remediation task failed | Policy > Remediation > the task > the resource > **Related events**. A missing role shows up as an authorization error |
| Agent installed, but no heartbeat | The second query in `queries/coverage.kql`. The agent may be using an identity the VM doesn't have |

## Clean up

Remove the subscription roles **before** the resource group. Deleting the identity first leaves role assignments that point at nothing.

1. Remove the roles. If this stops with "policy identity not found", don't go on to step 3. Check the subscription and resource group name first:

   ```bash
   SUB_SCOPE="/subscriptions/$(az account show --query id --output tsv)"
   POLICY_ID=$(az identity show --resource-group rg-ep07-ama-policy --name id-ep07-policy --query principalId --output tsv)
   az role assignment delete --assignee-object-id "${POLICY_ID:?policy identity not found}" --scope "$SUB_SCOPE"
   ```

2. Check that the roles are gone. This should print nothing. If it lists any roles, run step 1 again:

   ```bash
   az role assignment list --assignee-object-id "${POLICY_ID:?policy identity not found}" --scope "$SUB_SCOPE" --query "[].roleDefinitionName" --output tsv
   ```

3. Delete everything else, including the policy assignments:

   ```bash
   az group delete --name rg-ep07-ama-policy
   ```

4. Check that no policy assignments are left. This should print nothing:

   ```bash
   az policy assignment list --disable-scope-strict-match --query "[?starts_with(name, 'ep07')].name" --output tsv
   ```

## Use it for real

- Assign at a management group instead of a resource group, and give the policy identity its roles there too.
- Deploy with `enforcementMode=DoNotEnforce` first. You can review compliance, and still start remediation tasks by hand, before policy acts by itself.
- If you run the Azure landing zone accelerator, you already have the first assignment, `Deploy-VM-Monitoring`. Add only the extra rules.
- Scale sets and Arc servers have their own initiatives. This lab covers Azure VMs only.
