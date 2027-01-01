# Build a Free Daily Patch Report for Your Azure VMs

**Length:** about 11 minutes
**Problem it solves:** nobody can say which servers are unpatched today without signing in to several places.
**Promise:** by the end, one private web page answers that every morning, for free, and only the right people can open it.
**Status:** hold for recording and deployment; the web publisher needs access and status verification. The read-only queries reuse the landing zone’s assessment and policy data after episode 9. No additional policy or monitoring is deployed. See the [lab guide](README.md).

## 0:00 Hook

> **Screen:** the finished report, full screen. Lab VMs only. 🔶

Which of your servers are missing security updates *today*?

This page knows. It updates itself every morning. I don't run a server for it, and it doesn't cost me anything.

But look at it again. Server names, and exactly what's wrong with each one. **For an attacker, that's a shopping list.** So we're going to build it, lock it, and then try to break in.

## 0:40 The plan, and what's free

> **Screen:** diagram 1: runbook, Resource Graph, App Service, then the app registration and the group in front of the reader. Add one part at a time. *(to draw)*

Three parts, and a lock.

A **runbook** in Azure Automation. That's a PowerShell script on a timer. You get five hundred free minutes a month.

It asks **Azure Resource Graph** what's wrong. The report reads Update Manager and Azure Policy; it doesn’t need a new agent or workspace.

It publishes to **App Service**, on the Free plan. That's normally for web apps, but one page is fine.

And the lock: an **app registration** and a **group** in Entra ID. Those are free too.

> **Screen:** `lab/modules/lab.bicep`. Highlight `skuName: 'Free'`, then `skuName: 'F1'`.

Two settings to copy. Both of these are on their Free plan. If I use up my minutes, the runbook fails or the site stops until tomorrow. On a paid plan it would keep going, and I'd get a bill. I'd rather have the failure.

## 1:50 Three questions

> **Screen:** Resource Graph Explorer. Run query 1 from `queries/report.kql`. 🔶

The whole report is three questions.

One: list every VM, and its last update check.

> **Screen:** query 2. 🔶

Two: which security updates are missing? This data comes from Update Manager. For Azure VMs, that's free.

> **Screen:** query 3. 🔶

Three: which policies does each VM fail? Same tool, different table.

If that's all you need, you can stop here and save the queries. The rest is for people who don't have access to Azure, or don't want to open it.

## 3:15 "Not checked" isn't good news

> **Screen:** query 1 again. Highlight a VM with an empty `checkStatus`. 🔶

Look at this one. Zero updates missing. Great, right?

No. **Nobody checked it.** Update results stay in Resource Graph for seven days. If a VM hasn't been checked in that time, there's no row, and an easy script turns that into a zero.

> **Screen:** `New-ReportBody` in the runbook. Highlight `'Not checked'`.

So the report keeps "none missing" and "not checked" apart. Whatever tool you use, check what it does here.

## 4:00 Two locks: tenant and group

> **Screen:** `lab/modules/access.bicep`. Highlight `signInAudience: 'AzureADMyOrg'`.

Now the lock. It has two halves.

Half one is the **app registration**. It tells Microsoft's sign-in page about my site. And this line says: accounts from *my* tenant only. Somebody's personal account, or an account from another company, doesn't get past the sign-in page.

A lot of people stop there. But my tenant might have five thousand people in it. **Signed in isn't the same as allowed in.**

> **Screen:** the `readers` group in the same file. Then `allowedPrincipals` in `lab.bicep`.

So half two is a **group**. The site looks for that group in your sign-in token. If you're not in it, you get a 403. I manage the list in Entra, like everything else, and my code never needs to know anybody's name.

> **Screen:** highlight `trustSiteIdentity`.

One more thing, because it usually goes wrong a year later. An app like this normally has a client secret. Secrets expire, and they leak. This one doesn't have one. The site proves who it is with its managed identity.

## 5:30 Lock first, data second

> **Screen:** `# ---- Run ----` in the runbook. Highlight both `Assert-Locked` lines, then the function.

What if somebody turns sign-in off next month, to test something? The runbook would happily publish my shopping list to the internet.

So it checks first. It reads the settings: one tenant, and at least one group. Then it visits the page like a stranger would, and expects to be told to sign in. The design checks before and after publishing. Removal of an old page is best effort; a failed settings read or failed removal is not a guarantee that the page is blank. Prove the intended group access before trusting this design with any data.

After it publishes, it checks again.

> **Screen:** `Publish-Page`. Highlight `Get-AzAccessToken`.

And it publishes with its own identity. The old publishing passwords are turned off.

## 6:40 Run it

> **Screen:** the what-if, then the deployment. Cut. Start the runbook. 🔶

Deploy it, wait ten minutes for the permissions, and start it by hand.

> **Screen:** the job output: "Published a report on ... VMs". 🔶

Published. That line only shows up if both checks passed.

## 7:30 Try to break in

> **Screen:** the `curl` command and its result. 🔶

Try one: a stranger. "Go and sign in."

> **Screen:** a private window. Sign in with an account from another tenant. Blur the address. 🔶

Try two: a real Microsoft account from somewhere else. Turned away at the door.

> **Screen:** a new private window. Sign in with an account from the test tenant that isn't in the group. The 403. 🔶

Try three: somebody who works here. The password's right, the tenant's right. 403. **That's the test most people skip.**

> **Screen:** add that account to the group. New private window. The report appears. 🔶

Now I add that person to the group. New window, sign in again. And there's the report.

## 9:00 What free doesn't give you

> **Screen:** the "Is this right for real servers?" table in the lab guide.

Would I use this at work? The lock, yes. The Free plan, no.

There's no promise about uptime, and Microsoft says the Free plan isn't for production. Moving up a plan is one line. The app registration and the group stay the same.

If you have Entra ID P1, add Conditional Access and require multifactor authentication for this app. That's a big reason to use your own app registration.

And if everybody who reads this already has access to Azure, don't build a web page at all. Put the same three queries in a workbook. It uses the permissions they already have.

## 10:00 The bill

> **Screen:** cut. "Two days later". Cost analysis, grouped by meter. Then the job list, with the run times. 🔶

Two days later. Automation, zero. App Service, zero.

Each run takes about *(real number)* minutes. Every day for a month, that's well inside five hundred.

## 10:30 Wrap

> **Screen:** the report again.

One page, every morning. What's missing, what failed, and what nobody checked. And only the right people can open it.

If many machines have no recent record, return to the policy and patching lessons. Check effective ALZ assessment first; a maintenance schedule controls installation, not whether an assessment record exists.

---

## Title and thumbnail

- **Title:** Build a Free Daily Patch Report for Your Azure VMs
- **Alternative:** I Published My Unpatched Servers (Then Tried to Break In)
- **Thumbnail:** the report with a padlock over it, and "$0". *(to draw, Graphite on Data cloud)*
- **Short:** "Signed in isn't allowed in", cut from 4:00 and 7:30

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

**The lock. Test this first, because the episode depends on it**

- [ ] The group rule works for people. Microsoft's API lists `allowedPrincipals.groups`, but the how-to page only describes `identities`
- [ ] Sign-in works on the Free plan, with the managed identity in place of a secret. The docs I read don't say which plans support this. If it doesn't work, use a client secret
- [ ] An account in the tenant but not in the group gets a 403. An account from another tenant is refused at sign-in
- [ ] A group member gets in. After removal, they lose access within an hour
- [ ] A stranger gets a 302 or a 401. Note which one `curl` shows
- [ ] Turn sign-in off, run the runbook, and check that it refuses to publish. It should also replace the old report with an empty page. **Do this with lab VMs only,** because the old report is open to anyone until the runbook runs

**Publishing**

- [ ] The runbook can publish the zip with its own identity, and with publishing passwords off
- [ ] The runbook runs on PowerShell 5.1 with the modules a new account comes with. It has only been run on PowerShell 7.6
- [ ] The deployment creates the app registration and the group, and works on the Automation `Free` plan. Some subscriptions have no quota for Free App Service in some regions
- [ ] The scheduled run works, not only a manual one

**The report**

- [ ] All three queries return what the portal shows. Look for policies assigned at a management group, which may show their short name
- [ ] A VM with no recent check shows as "Not checked"
- [ ] Confirm the results against existing ALZ assessment and inherited policy data. Do not create an audit assignment just to make the report populate.

**The bill**

- [ ] Automation and App Service cost zero after two days. **Don't record 10:00 until then**
- [ ] The length of a normal run. Two to four minutes is a guess

**In the week you record**

- [ ] Recheck every limit. The pricing pages were read from saved copies.
- [ ] No tenant names, subscription IDs, email addresses or real server names are visible in any shot

## Sources

Checked December 30 and 31, 2026. Pages marked † are Azure pricing pages, read from copies saved in late October 2026.

| Claim | Source |
|---|---|
| Automation (500 minutes) and App Service (10 apps, 1 GB, 1 hour a day) are always free | [Free services](https://azure.microsoft.com/en-gb/pricing/free-services/) † |
| 500 free minutes of job run time a month | [Automation pricing](https://azure.microsoft.com/en-us/pricing/details/automation/) |
| The 500 minutes are per subscription; a sandbox gets 400 MB of memory | [Automation limits](https://learn.microsoft.com/en-us/azure/automation/automation-subscription-limits-faq) |
| On the Free plan, jobs fail after 500 minutes | [Archived Microsoft blog post](https://learn.microsoft.com/en-us/archive/blogs/msoms/automation-jobs-fail-with-the-quota-for-the-monthly-total-job-run-time-have-been-reached) |
| PowerShell 5.1, 7.4 and 7.6 are supported for runbooks | [Runbook types](https://learn.microsoft.com/azure/automation/automation-runbook-types) |
| Free App Service plan: 60 CPU minutes a day, 1 GB, no SLA, not for production | [App Service pricing](https://azure.microsoft.com/en-us/pricing/details/app-service/plans) |
| App registration, redirect address, managed identity instead of a secret, 403 when the policy isn't met | [App Service with Entra](https://learn.microsoft.com/en-us/azure/app-service/configure-authentication-provider-aad) |
| `allowedPrincipals.groups`; session cookie settings | [Auth settings API](https://learn.microsoft.com/rest/api/appservice/web-apps/update-auth-settings-v-2) |
| Groups in the token, and the limit of 200 | [Optional claims](https://learn.microsoft.com/entra/identity-platform/optional-claims) |
| Assigning a group to an app needs Entra ID P1 or P2 | [Assign users and groups](https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/assign-user-or-group-access-portal) |
| Publishing a zip with an Entra token | [Deploy files](https://learn.microsoft.com/en-us/azure/app-service/deploy-zip) and [authentication types](https://learn.microsoft.com/en-my/azure/app-service/deploy-authentication-types) |
| Website Contributor can publish | [Kudu](https://learn.microsoft.com/azure/app-service/resources-kudu) |
| Apps and groups in Bicep; personal accounts aren't supported | [Applications reference](https://learn.microsoft.com/en-us/graph/templates/reference/applications?view=graph-bicep-1.0) and [known issues](https://learn.microsoft.com/en-us/graph/templates/known-issues-graph-bicep?view=graph-bicep-1.0) |
| The latest update check is kept for 7 days | [Update Manager data](https://learn.microsoft.com/azure/update-manager/query-logs) |
| Periodic assessment checks every 24 hours | [Periodic assessment](https://learn.microsoft.com/azure/update-center/periodic-assessment-at-scale) |
| Policy results in Resource Graph | [Policy sample queries](https://learn.microsoft.com/en-za/azure/governance/policy/samples/resource-graph-samples) |
| Update Manager is free for Azure VMs | [Update Manager pricing](https://azure.microsoft.com/en-us/pricing/details/azure-update-management-center/) † |
