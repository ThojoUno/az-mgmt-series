# Episode 22: A free daily report on your Azure VMs

- [script.md](script.md): full script with screen directions
- [description.md](description.md): video description, ready to paste
- [lab/](lab): the Bicep, and the runbook ([`Publish-EstateReport.ps1`](lab/Publish-EstateReport.ps1))
- [queries/](queries): the report's queries, to try in Azure Resource Graph Explorer

**Status: hold for recording and deployment.** Use only the read-only queries with the existing test series environment for now. The web publisher has not been proven in Azure. Its authentication settings read does not use the documented `/list` route, and the runbook needs tests for assessment failures and warnings. Use synthetic data when validating access. See [App Service auth settings read API](https://learn.microsoft.com/en-us/rest/api/appservice/web-apps/get-auth-settings-v-2?view=rest-appservice-2024-11-01).

```text
Automation runbook, daily ──reads──> Azure Resource Graph (updates and policy results)
        │
        └── checks the lock, then publishes ──> App Service (Free)
                                                    │
                     app registration: your tenant only, then group: Estate report readers
```

## Before you start

- You need **Owner** on a test subscription, because the lab creates role assignments.
- You also need to be able to create an app registration and a security group. By default, members of a tenant can. If yours has turned that off, you need the Application Developer and Groups Administrator roles. Use a work or school account: Microsoft doesn't support this kind of deployment with a personal one.
- **The report lists every VM in the subscription**, with the updates each one is missing. Use a test subscription.
- **What it costs:** Automation, App Service, the app registration and the group all have an always-free option, and the lab uses it. A test VM costs money while it exists.
- This is an optional extra after AMBA (episodes 10–11). Use the [platform handoff](../../docs/platform-handoff.md) and the existing [episode 9 workloads](../09-patch-with-policy/README.md). No new VM, workspace, periodic assessment policy, or alerts are needed.
- Use Bash, with Azure CLI signed in to your test tenant. Azure Cloud Shell works. Run everything from this folder, in one terminal.
- Allow about an hour, then come back two days later to look at the bill.

Check the tenant and subscription first:

```bash
az account show --query "{tenant: tenantId, subscription: name}" --output table
```

These should all print `Registered`:

```bash
for p in Automation Web ManagedIdentity PolicyInsights Compute; do az provider show --namespace Microsoft.$p --query registrationState --output tsv; done
```

## 1. Check the existing data

Use the dedicated test subscription in Resource Graph Explorer and run [the report queries](queries/report.kql). Compare the existing episode 9 Windows or Linux VM with its last result in Azure Update Manager. The publisher reads assessment records; it does not initiate assessments. If there is no recent result, investigate the existing `Enable-AUM-CheckUpdates` assignment using episode 5/9. Don't assign another policy or deploy a VM for this report.

## 2. Deploy (blocked until the status checks above pass)

The remaining steps document the intended test, not a ready-to-run lab.

```bash
az deployment sub what-if --name ep22-lab --location eastus --parameters lab/main.bicepparam
```

```bash
az deployment sub create --name ep22-lab --location eastus --parameters lab/main.bicepparam
```

Automation downloads the runbook from this public repo. To use your own copy, add `--parameters runbookUri=<raw URL>`.

> Deploy it once. A second deployment may fail, because the module tries to add the schedule link again. To change something, clean up and start over.

Save the names for the next steps:

```bash
out() { az deployment sub show --name ep22-lab --query "properties.outputs.$1.value" --output tsv; }
export SITE="$(out siteName)" SITE_HOST="$(out siteHost)" ACCOUNT="$(out automationAccountName)"
export CLIENT_ID="$(out clientId)" READERS="$(out readersGroupId)"
export SUB_ID="$(az account show --query id --output tsv)"
echo "https://$SITE_HOST"
```

## 3. Run it now

The first scheduled run is at 06:00 UTC tomorrow. Wait about 10 minutes for the role assignments to apply, then start one by hand. The CLI may ask to install its `automation` extension:

```bash
az automation runbook start --resource-group rg-estate-report --automation-account-name "$ACCOUNT" --name Publish-EstateReport --parameters SubscriptionId="$SUB_ID" ResourceGroupName=rg-estate-report SiteName="$SITE"
```

In the portal, open the Automation account, then **Jobs**. The output ends with `Published a report on ... VMs`.

## 4. Prove that it's locked

Do this before you add anyone to the group.

1. Ask for the page as a stranger. Expect `302` with a Microsoft sign-in address, or `401`. It must not be `200`:

   ```bash
   curl -s -o /dev/null -w '%{http_code} %{redirect_url}\n' "https://$SITE_HOST/"
   ```

2. Open the page in a private browser window and sign in with your own account. You should get a **403**, even though you built it. You're in the tenant, but not in the group.
3. If you have an account from another tenant, try that too. Microsoft's sign-in page should turn it away.

The first person to sign in may be asked to let the app read their basic profile. If your tenant needs an administrator to approve that, open the app registration's **API permissions** page and grant it there.

## 5. Let yourself in

1. Add yourself to the group:

   ```bash
   az ad group member add --group "$READERS" --member-id "$(az ad signed-in-user show --query id --output tsv)"
   ```

2. Open a **new** private window and sign in again. The site reads your groups when you sign in, so an old session still says no. You should see the report.
3. See who's on the list at any time:

   ```bash
   az ad group member list --group "$READERS" --query "[].displayName" --output tsv
   ```

Removing someone from the group works the same way in reverse. They lose access when their session ends, within an hour.

## 6. Read the report

- **Not checked** isn't good news. It means there's no result from the last seven days. A VM has to be running to be checked.
- **Policies failed** shows visible noncompliant VM policy state. It is not a complete compliance inventory if the reader cannot see inherited policy metadata. Compare with the actual ALZ assignment in Azure Policy; the report does not assign or modify it.
- Periodic assessment belongs to ALZ. Patch schedules are separate, as covered in [episode 9](../09-patch-with-policy/README.md).

## 7. Check the bill

Wait two days. Open **Cost Management > Cost analysis**, filter on the `rg-estate-report` resource group, and group by **Meter**. Then add up the minutes in the Automation account's **Jobs** list and compare them with the free 500.

## Is this right for real servers?

A list of unpatched servers is useful to an attacker, so know what you have.

| | This lab |
|---|---|
| Who can sign in | Only accounts in your tenant, including guests you've invited |
| Who gets in | Only members of one group |
| Passwords and secrets | None. The site and the runbook use managed identities, and publishing passwords are off |
| People who leave | Disabling their account stops new sign-ins, and an open session ends within an hour |
| Uptime | No service level agreement. Microsoft says the Free plan isn't for production |

- **For work, move the App Service plan to Basic or higher.** That costs money. The sign-in and the group stay the same.
- **With Microsoft Entra ID P1**, add a Conditional Access policy that requires multifactor authentication for this app. You can also turn on **Assignment required** for the enterprise app and assign the group, so that Entra turns people away before they reach the site.
- **More than 200 groups:** Entra leaves the group list out of the token for people in more than 200 groups, so they should be refused, even if they're in the right one.
- **If someone turns sign-in off,** the last report is open to anyone until the next run takes it down. That can be a day.
- **Other ways in:** anyone with Contributor on the resource group can change the lock, and the group's owners can change the list.
- **If your readers have Azure access,** use an Azure workbook with the same queries instead. It respects the access they already have, and there's no page to protect.

## If something doesn't happen

| What you see | Look at |
|---|---|
| The deployment can't download the runbook | `runbookUri`. Open it while signed out. It has to be public |
| `Forbidden` or `AuthorizationFailed` in the job | The role assignments are too new. Wait 10 minutes and run it again |
| `The site does not limit access to a group` or `does not ask strangers to sign in` | The runbook took the report down, as designed. Look at the app's **Authentication** page |
| The deployment can't create the app or the group | Your permissions in Entra ID, not in Azure |
| `Another object with the same value for property uniqueName` | You deleted the lab before, and Entra keeps deleted apps for 30 days. Delete it permanently under **App registrations > Deleted applications**, or use another resource group name |
| 403 after you join the group | An old session. Close every private window and sign in again |
| 403 with "site disabled" or "quota exceeded" | The Free plan's 60 CPU minutes for the day are used up. It starts again the next day |
| Your VM isn't listed | It's in another subscription. The report covers one |
| The date on the page is old | The Automation account's **Jobs**. On the Free plan, jobs fail after 500 minutes in a month |

## Clean up

1. Remove the runbook's own Reader role at subscription scope:

   ```bash
   PRINCIPAL="$(az resource show --resource-group rg-estate-report --resource-type Microsoft.Automation/automationAccounts --name "$ACCOUNT" --query identity.principalId --output tsv)"
   az role assignment delete --assignee "$PRINCIPAL" --role Reader --scope "/subscriptions/$SUB_ID"
   ```

2. Delete the app registration and the group. They belong to the tenant, not the subscription:

   ```bash
   az ad app delete --id "$CLIENT_ID"
   az ad group delete --group "$READERS"
   ```

3. Delete only the report's resource group. Leave the workload, ALZ and AMBA in place:

   ```bash
   az group delete --name rg-estate-report
   ```
