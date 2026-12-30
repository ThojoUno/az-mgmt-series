# Episode 22: A free daily report on your Azure VMs

- [script.md](script.md): full script with screen directions
- [description.md](description.md): video description, ready to paste
- [lab/](lab): the Bicep, and the runbook ([`Publish-EstateReport.ps1`](lab/Publish-EstateReport.ps1))
- [queries/](queries): the report's queries, to try in Azure Resource Graph Explorer

**Status:** the template compiles. The runbook has been tested with fake Azure responses, and the sign-in rules in the Static Web Apps emulator. Nothing has been validated against Azure or deployed yet.

```text
Automation runbook, daily ──reads──> Azure Resource Graph (updates and policy results)
        │
        ├── puts a zip in a storage account for a minute or two
        └── asks Static Web Apps to fetch it ──> a page that only invited people can open
```

## Before you start

- You need **Owner** on a test subscription, because the lab creates role assignments.
- **The report lists every VM in the subscription**, with the updates each one is missing. Use a test subscription.
- **What it costs:** Automation and Static Web Apps stay inside their always-free limits. The storage account isn't always free. It holds one small file for a minute or two a day, so expect a tiny charge. A test VM costs money while it exists.
- If you built the $0 landing zone from episode 0, use another subscription. Its policy blocks Automation accounts, Static Web Apps and storage accounts.
- Use Bash, with Azure CLI signed in to your test tenant. Azure Cloud Shell works. Run everything from this folder, in one terminal.
- Allow about an hour, then come back two days later to look at the bill.

Check the tenant and subscription first:

```bash
az account show --query "{tenant: tenantId, subscription: name}" --output table
```

These should all print `Registered`:

```bash
for p in Automation Web Storage PolicyInsights Compute; do az provider show --namespace Microsoft.$p --query registrationState --output tsv; done
```

## 1. Have something to report

You need at least one running VM. If you have a test VM already, skip to step 3. The [episode 9 lab](../09-patch-with-policy/README.md) works too.

1. Pick an older Windows image, so that updates are missing:

   ```bash
   az vm image list --location eastus2 --publisher MicrosoftWindowsServer --offer WindowsServer --sku 2022-datacenter-g2 --all --query "[?sku=='2022-datacenter-g2'].version" --output tsv
   ```

2. Create the VM. It gets a public IP address so that it can reach Windows Update, and nothing can connect in:

   ```bash
   az group create --name rg-ep22-vm --location eastus2
   az vm create --resource-group rg-ep22-vm --name vm-ep22 --image "MicrosoftWindowsServer:WindowsServer:2022-datacenter-g2:<version from the list>" --size Standard_B2as_v2 --admin-username azureuser --admin-password "$(openssl rand -base64 24)aA1!" --public-ip-sku Standard --nsg-rule NONE
   ```

3. Check it for updates. This only looks. It doesn't install anything:

   ```bash
   az vm assess-patches --resource-group rg-ep22-vm --name vm-ep22
   ```

## 2. Deploy

```bash
az deployment sub what-if --name ep22-lab --location eastus2 --parameters lab/main.bicepparam
```

```bash
az deployment sub create --name ep22-lab --location eastus2 --parameters lab/main.bicepparam
```

Automation downloads the runbook from this public repo. To use your own copy, add `--parameters runbookUri=<raw URL>`.

> Deploy it once. A second deployment may fail, because the module tries to add the schedule link again. To change something, clean up and start over.

Save the names for the next steps:

```bash
out() { az deployment sub show --name ep22-lab --query "properties.outputs.$1.value" --output tsv; }
export SITE="$(out siteName)" SITE_HOST="$(out siteHost)" ACCOUNT="$(out automationAccountName)" STORAGE="$(out storageAccountName)"
export SUB_ID="$(az account show --query id --output tsv)"
echo "https://$SITE_HOST"
```

## 3. Run it now

The first scheduled run is at 06:00 UTC tomorrow. Wait about 10 minutes for the role assignments to apply, then start one by hand. The CLI may ask to install its `automation` extension:

```bash
az automation runbook start --resource-group rg-estate-report --automation-account-name "$ACCOUNT" --name Publish-EstateReport --parameters SubscriptionId="$SUB_ID" ResourceGroupName=rg-estate-report SiteName="$SITE" StorageAccountName="$STORAGE"
```

In the portal, open the Automation account, then **Jobs**. The first run publishes twice: an empty page with the lock on it, then the report. The output ends with `Published a report on ... VMs`.

## 4. Prove that it's locked

Do this before you invite anyone.

1. Ask for the page as a stranger. Expect `302` and a sign-in address, not `200`:

   ```bash
   curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "https://$SITE_HOST/"
   ```

2. Open the page in a private browser window and sign in with your Microsoft account. You should **still** not see the report. Signing in proves who you are. It doesn't put you on the list.

## 5. Invite yourself

1. Create an invitation that works for one hour:

   ```bash
   az staticwebapp users invite --resource-group rg-estate-report --name "$SITE" --authentication-provider AAD --user-details "<your email address>" --roles report-reader --domain "$SITE_HOST" --invitation-expiration-in-hours 1
   ```

2. Open the link it returns, and sign in with that same account. You should see the report.
3. See who's on the list at any time:

   ```bash
   az staticwebapp users list --resource-group rg-estate-report --name "$SITE" --output table
   ```

To remove someone, open the Static Web App in the portal, then **Role management**.

## 6. Read the report

- **Not checked** isn't good news. It means there's no result from the last seven days. A VM has to be running to be checked.
- **Policies failed** should include *VMs should check for updates every day*, unless periodic assessment is on. Policy can take a while to look at a new assignment. To hurry it, run `az policy state trigger-scan --resource-group rg-ep22-vm`, then run the report again.
- To turn on daily checks, set `Enable periodic assessment` in Update Manager, or use policy as in [episode 9](../09-patch-with-policy/README.md).

## 7. Check the bill

Wait two days. Open **Cost Management > Cost analysis**, filter on the `rg-estate-report` resource group, and group by **Meter**. Then add up the minutes in the Automation account's **Jobs** list and compare them with the free 500.

## Is this right for real servers?

A list of unpatched servers is useful to an attacker, so be honest about what the free plan gives you.

| | Free plan | Standard plan (paid) |
|---|---|---|
| Who can try to sign in | Anyone with a Microsoft account | Only your tenant, with your own Entra app registration |
| Who gets in | Up to 25 people you invite | The same, or roles assigned by a function |
| Limit by IP address, or private endpoint | No | Yes |
| Service level agreement | No | Yes |
| Microsoft's description | "For personal projects" | "For production apps" |

- **People who leave:** remove them from the list yourself. Nothing here does it for you.
- **Other ways in:** anyone with Contributor on the resource group can change the lock or the guest list.
- **If your readers have Azure access,** use an Azure workbook with the same queries instead. It respects the access they already have, and there's no page to protect.

## If something doesn't happen

| What you see | Look at |
|---|---|
| The deployment can't download the runbook | `runbookUri`. Open it while signed out. It has to be public |
| `Forbidden` or `AuthorizationFailed` in the job | The role assignments are too new. Wait 10 minutes and run it again |
| `The site is still open to strangers` | The runbook refused to publish, as designed. Open the site and see what it shows |
| `The page wasn't published within 5 minutes` | The Static Web App's **Environments** page, for its status |
| Your VM isn't listed | It's in another subscription. The report covers one |
| The date on the page is old | The Automation account's **Jobs**. On the Free plan, jobs fail after 500 minutes in a month |

## Clean up

1. Remove the runbook's Reader role and the policy assignment. They aren't in the resource group:

   ```bash
   PRINCIPAL="$(az resource show --resource-group rg-estate-report --resource-type Microsoft.Automation/automationAccounts --name "$ACCOUNT" --query identity.principalId --output tsv)"
   az role assignment delete --assignee "$PRINCIPAL" --role Reader --scope "/subscriptions/$SUB_ID"
   az policy assignment delete --name estate-periodic-check
   ```

2. Delete the resource groups. Skip the second one if you used your own VM:

   ```bash
   az group delete --name rg-estate-report
   az group delete --name rg-ep22-vm
   ```
