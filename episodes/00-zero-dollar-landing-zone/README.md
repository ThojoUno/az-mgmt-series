# Episode 0: How much of a landing zone can you build for $0?

- [script.md](script.md): full script with screen directions
- [description.md](description.md): video description, ready to paste
- [lab/](lab): management groups and policies (`platform.bicep`), then everything inside the subscription (`main.bicep`)
- [queries/](queries): what isn't on the $0 list, what was blocked, and which logs count toward the bill

**Status:** the templates compile. Nothing here has been validated against Azure or deployed yet, and the $0 bill isn't proven.

## Before you start

- **Use an empty test subscription.** Step 4 blocks new resources that aren't on the list, and also blocks *changes* to existing ones, such as resizing a VM. What's already running keeps running.
- You need **Owner** on that subscription, and on the management group you build under. In a new tenant nobody has access to the root management group, so a Global Administrator has to [elevate their access](https://learn.microsoft.com/azure/role-based-access-control/elevate-access-global-admin) first.
- **It should cost nothing**, with two conditions. The free 5 GB of logs is shared by your whole billing account, so other workspaces may already use it. And don't add anything that isn't in this lab.
- A new subscription can take up to 48 hours before budgets work.
- Use Bash, with Azure CLI signed in to your test tenant. Azure Cloud Shell works, but it can create a storage account, which isn't free. Run everything from this folder, in one terminal.
- Allow about an hour, then come back two days later to look at the bill.

Check the tenant and subscription first:

```bash
az account show --query "{tenant: tenantId, subscription: name}" --output table
```

These should all print `Registered`:

```bash
for p in Network Insights OperationalInsights PolicyInsights Consumption; do az provider show --namespace Microsoft.$p --query registrationState --output tsv; done
```

## 1. Build the management groups

1. Save your subscription, the group it's in now, and the group to build under. This uses the root group:

   ```bash
   export SUB_ID="$(az account show --query id --output tsv)"
   export PARENT_MG="$(az account show --query tenantId --output tsv)"
   export OLD_MG="$(az account management-group entities list --query "[?name=='$SUB_ID'].parent.id | [0]" --output tsv | sed 's|.*/||')"
   echo "Now in: $OLD_MG"
   ```

   If `OLD_MG` is empty, stop. You need it to put the subscription back.

2. Preview, then deploy. The policies start in `Audit`, so nothing is blocked yet:

   ```bash
   az deployment mg what-if --name ep00-platform --management-group-id "$PARENT_MG" --location eastus --parameters lab/platform.bicepparam
   ```

   ```bash
   az deployment mg create --name ep00-platform --management-group-id "$PARENT_MG" --location eastus --parameters lab/platform.bicepparam
   ```

   If it says `mg-zero` can't be found, wait a minute and run it again. New management groups can take a moment to show up.

3. Move the subscription in. It loses the policies and access it inherits from its old group, and gets the new ones:

   ```bash
   az account management-group subscription add --name mg-zero-landingzones --subscription "$SUB_ID"
   ```

## 2. Fill the subscription

1. Set the address for alerts and budget emails:

   ```bash
   export ALERT_EMAIL="<your address>"
   ```

2. Preview, then deploy:

   ```bash
   az deployment sub what-if --name ep00-lab --location eastus --parameters lab/main.bicepparam
   ```

   ```bash
   az deployment sub create --name ep00-lab --location eastus --parameters lab/main.bicepparam
   ```

You now have a budget, the activity log in a workspace, two alerts and a network.

## 3. Look before you block

1. In **Azure Resource Graph Explorer**, run [`queries/not-on-the-list.kql`](queries/not-on-the-list.kql). In an empty subscription it should return nothing.
2. Ask policy to check too. This can take several minutes. Then open **Policy > Compliance**:

   ```bash
   az policy state trigger-scan --resource-group rg-zero
   ```

## 4. Block anything that isn't free

1. Preview and deploy again with `Deny`:

   ```bash
   az deployment mg what-if --name ep00-platform --management-group-id "$PARENT_MG" --location eastus --parameters lab/platform.bicepparam --parameters policyEffect=Deny
   ```

   ```bash
   az deployment mg create --name ep00-platform --management-group-id "$PARENT_MG" --location eastus --parameters lab/platform.bicepparam --parameters policyEffect=Deny
   ```

2. Wait at least five minutes for the change to apply. Then try to create a public IP address. It should fail with `RequestDisallowedByPolicy`:

   ```bash
   az network public-ip create --resource-group rg-zero --name pip-test --location eastus --sku Standard
   ```

   If it succeeds, the policy hasn't applied yet. Delete the address, because it's billed by the hour, then wait and try again:

   ```bash
   az network public-ip delete --resource-group rg-zero --name pip-test
   ```

## 5. Set off the free alert

1. Add a rule to the network security group. It blocks Telnet, so it's harmless:

   ```bash
   az network nsg rule create --resource-group rg-zero --nsg-name nsg-zero --name deny-telnet --priority 100 --access Deny --protocol Tcp --destination-port-ranges 23
   ```

2. Wait for the email. Then run the queries in [`queries/logs.kql`](queries/logs.kql) in the `log-zero` workspace. The first activity can take a while to arrive.

## 6. Check the bill

Wait two days. Then open **Cost Management > Cost analysis** for the subscription, and group by **Resource**. Expect $0.00, and no budget email.

## See where the bill starts

The next thing most people add is a VM. Look up today's prices for your region before you do. This API is public and needs no sign-in. The command hasn't been tested yet:

```bash
curl -sG "https://prices.azure.com/api/retail/prices" --data-urlencode "\$filter=armRegionName eq 'eastus' and armSkuName eq 'Standard_B2as_v2' and priceType eq 'Consumption'" | jq -r '.Items[] | [.productName, .skuName, .retailPrice, .unitOfMeasure] | @tsv'
```

| Add this | What you pay for |
|---|---|
| A VM | The time it runs, and its disk even while it's off |
| A way out to the internet | A public IP address or a NAT gateway, by the hour |
| A second network | Traffic between peered networks, charged at both ends |
| VM logs | Every GB past the free 5 GB |
| Log search alerts | Each rule |
| Arc servers | Update Manager and machine configuration, with some exceptions |
| A paid Defender for Cloud plan | Each protected resource. **The policy in this lab doesn't block this** |

## If something doesn't happen

| What you see | Look at |
|---|---|
| `AuthorizationFailed` in step 1 | You don't have access to the parent management group. See [Before you start](#before-you-start) |
| The public IP address was created in step 4 | Wait longer. Check that the subscription is in `mg-zero-landingzones`, and that the policy's effect is `Deny` |
| No email in step 5 | Your junk folder, and that `ag-zero` has the right address |
| The budget didn't deploy | Your subscription may be too new, or its billing type may not support budgets |
| The bill isn't $0 | **Cost analysis**, grouped by **Resource**, then by **Meter** |

## Clean up

If you opened a new terminal, set `SUB_ID` again, and set `OLD_MG` to the group you wrote down in step 1.

1. Move the subscription back **first**. This also removes the block:

   ```bash
   az account management-group subscription add --name "$OLD_MG" --subscription "$SUB_ID"
   ```

2. Delete what's in the subscription. The budget and the activity log setting aren't in the resource group:

   ```bash
   az consumption budget delete --budget-name budget-zero
   az monitor diagnostic-settings subscription delete --name ds-zero-activity-log --yes
   az group delete --name rg-zero
   ```

3. Delete the policy assignments, then the management groups from the bottom up:

   ```bash
   for name in zero-allowed-types zero-allowed-locations; do az policy assignment delete --name "$name" --scope /providers/Microsoft.Management/managementGroups/mg-zero; done
   for name in mg-zero-landingzones mg-zero-platform mg-zero; do az account management-group delete --name "$name"; done
   ```

4. If a Global Administrator elevated their access for this, turn that off again.

## Use it for real

- This is a small model of a landing zone, not a replacement for [Azure landing zones](https://aka.ms/alz). For the real one, use the accelerator. Microsoft lists its Terraform **management only** scenario at $0.00 a month in fixed costs, before log ingestion. This series uses the Bicep one, with `network_type: "none"`.
- "Only free types" suits a sandbox or a training subscription. For real workloads, use the same policy with the types your teams need.
- A budget and a daily cap both react late. Neither is a hard limit.
