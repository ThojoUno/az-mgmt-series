# Build a Free Daily Patch Report for Your Azure VMs

**Length:** about 11 minutes
**Problem it solves:** nobody can say which servers are unpatched today without signing in to several places.
**Promise:** by the end, one private web page answers that every morning, for close to nothing.
**Status:** draft. The Bicep compiles and the runbook passes tests with fake Azure responses. It hasn't been validated against Azure or deployed. Everything marked 🔶 needs a real run. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** the finished report, full screen. Lab VMs only. 🔶

Which of your servers are missing security updates *today*?

This page knows. It updates itself every morning. There's no server behind it, and it costs me close to nothing.

But look at it again. Server names, and exactly what's wrong with each one. **For an attacker, that's a shopping list.** So we're going to build it, lock it, and then try to break in.

## 0:40 The plan, and what's free

> **Screen:** diagram 1: runbook, Resource Graph, storage, Static Web App, reader. Add one part at a time. *(to draw)*

Four parts.

A **runbook** in Azure Automation. That's a PowerShell script on a timer. You get five hundred free minutes a month.

It asks **Azure Resource Graph** what's wrong. No Azure Monitor Agent, and no log workspace to pay for.

It publishes to a **Static Web App**. That's web hosting, with a free plan. And sign-in is built in.

> **Screen:** highlight the storage account in a different color.

And one part that's *not* always free: a storage account. The page sits there for a minute or two on its way out. I'll show you why it has to be there.

> **Screen:** `lab/modules/lab.bicep`. Highlight `skuName: 'Free'`.

One setting to copy. This account is on the **Free** plan. If I use up my five hundred minutes, the jobs fail. On Basic, they'd keep running, and I'd get a bill. I'd rather have the failure.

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

## 4:00 Lock first, data second

> **Screen:** the `$siteConfig` block at the top of the runbook.

Now the lock. It's a small config file. Every page needs a role called `report-reader`. If you're not signed in, you go to Microsoft's sign-in page.

And here's the mistake I want you to avoid. The *easy* version of this rule says `authenticated`. It looks right. But on the free plan, that means **anyone in the world with a Microsoft account**. Signed in isn't the same as allowed in.

So I use my own role, and I invite people to it by name.

> **Screen:** scroll to `# ---- Run ----`. Highlight the first `Test-SiteLocked`.

Then the order. The script visits the page like a stranger would. If it gets in, it publishes an empty page with the lock on it, and checks again. Still open? It stops. No lock, no data.

The lock also travels in the same zip as the report. You can't publish one without the other.

## 5:40 The catch

> **Screen:** the Static Web Apps CLI docs, then the Automation docs: "don't support calling processes".

You normally publish with a command-line tool. But a runbook in Azure **can't start programs**. PowerShell only.

> **Screen:** `Publish-Page`. Highlight `zipdeploy`, then `New-AzStorageBlobSASToken`.

There's another door. Azure has an API that says: here's a link to a zip, go and get it. A link. So the zip has to be *somewhere*, and that's why there's a storage account.

The link works for one hour. It's signed with the runbook's own identity, so there's no key and no stored password anywhere. And as soon as the page is up, the script deletes the zip.

> **Screen:** `lab.bicep`. Highlight `deleteRetentionPolicyEnabled: false`.

Really deletes it. This module keeps deleted files for six days unless you say otherwise. For a list of weak spots, I say otherwise.

## 7:00 Run it

> **Screen:** the what-if, then the deployment. Cut. Start the runbook. 🔶

Deploy it, wait ten minutes for the permissions, and start it by hand.

> **Screen:** the job output: "The site is not locked yet", then "Published a report on ... VMs". 🔶

There's the order we just talked about. Not locked, so an empty page first. Then the report.

## 7:45 Try to break in

> **Screen:** the `curl` command, and `302`. 🔶

Try one: a stranger. 302. "Go and sign in."

> **Screen:** a private window. Sign in with a test account that isn't invited. Blur the address. 🔶

Try two: a real Microsoft account that isn't on my list. Signed in, and still no report. **That's the test most people skip.**

> **Screen:** the invite command, with the address blurred. Open the link. The report appears. 🔶

Now I invite that account. Same person, same browser. And there's the report.

## 9:00 What's wrong with free

> **Screen:** diagram 2: Free and Standard side by side, from the table in the lab guide. *(to draw)*

Would I use this for real servers? Not on the free plan.

The lock works, but it's the only one. I can't limit it to my own company's accounts. I can't limit it by network. When someone leaves, I have to remember to remove them. And Microsoft describes this plan as being for personal projects.

The Standard plan fixes most of that, for a monthly fee. Same code.

And if everybody who reads this already has access to Azure, don't build a web page at all. Put the same three queries in a workbook. It uses the permissions they already have.

So: free for your lab. Standard, or a workbook, for work.

## 10:10 The bill

> **Screen:** cut. "Two days later". Cost analysis, grouped by meter. Then the job list, with the run times. 🔶

Two days later. Automation, zero. The web app, zero. Storage: *(read the real number)*.

Each run takes about *(real number)* minutes. Every day for a month, that's well inside five hundred.

## 10:40 Wrap

> **Screen:** the report again.

One page, every morning. What's missing, what failed, and what nobody checked.

If yours has a lot in that last group, watch the patching video next. That's how you get every VM checked and patched without doing it by hand.

---

## Title and thumbnail

- **Title:** Build a Free Daily Patch Report for Your Azure VMs
- **Alternative:** I Published My Unpatched Servers (Then Tried to Break In)
- **Thumbnail:** the report with a padlock over it, and "$0-ish". *(to draw, Graphite on Data cloud)*
- **Short:** "Signed in isn't allowed in", cut from 4:00 and 7:45

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

**Publishing. Test this first, because the episode depends on it**

- [ ] `zipdeploy` accepts a link to a zip in Blob Storage, and works on the Free plan. Microsoft documents the operation, but I found no worked example. The `provider` field is left out because it's optional
- [ ] The build at `builds/default` goes to `Ready` with a new `lastUpdatedOn`. The runbook waits for that before it deletes the zip
- [ ] The runbook runs on PowerShell 5.1 with the modules a new account comes with. It has only been run on PowerShell 7.6
- [ ] The deployment works on the Automation `Free` plan
- [ ] The scheduled run works, not only a manual one

**The lock**

- [ ] A stranger gets a 302, on the page and on a made-up address
- [ ] A signed-in account that isn't invited doesn't see the report. Note what it does see. In the emulator it's sent back to sign in, not shown an error
- [ ] An invited account gets in, and loses access after it's removed. Note how long that takes
- [ ] The storage container is empty after a run

**The report**

- [ ] All three queries return what the portal shows. Look for policies assigned at a management group, which may show their short name
- [ ] A VM with no recent check shows as "Not checked"
- [ ] The audit policy in `main.bicep` is the one called "Machines should be configured to periodically check for missing system updates". Its ID comes from a link in Microsoft's docs

**The bill**

- [ ] Automation and Static Web Apps cost zero after two days. Note the real storage charge. **Don't record 10:10 until then**
- [ ] The length of a normal run. Two to four minutes is a guess

**In the week you record**

- [ ] Recheck every limit. The pricing pages were read from saved copies. Look up the Standard plan's price for your currency
- [ ] No tenant names, subscription IDs, email addresses or real server names are visible in any shot

## Sources

Checked December 30, 2026. Pages marked † are Azure pricing pages, read from copies saved in late October 2026.

| Claim | Source |
|---|---|
| Automation (500 minutes) and Static Web Apps are always free; Blob Storage is free for 12 months, for new customers | [Free services](https://azure.microsoft.com/en-gb/pricing/free-services/) † |
| 500 free minutes of job run time a month | [Automation pricing](https://azure.microsoft.com/en-us/pricing/details/automation/) |
| The 500 minutes are per subscription; a sandbox gets 400 MB of memory | [Automation limits](https://learn.microsoft.com/en-us/azure/automation/automation-subscription-limits-faq) |
| On the Free plan, jobs fail after 500 minutes | [Archived Microsoft blog post](https://learn.microsoft.com/en-us/archive/blogs/msoms/automation-jobs-fail-with-the-quota-for-the-monthly-total-job-run-time-have-been-reached) |
| Runbooks in Azure can't call processes such as .exe files | [Runbook execution](https://learn.microsoft.com/azure/automation/automation-runbook-execution) |
| PowerShell 5.1, 7.4 and 7.6 are supported for runbooks | [Runbook types](https://learn.microsoft.com/azure/automation/automation-runbook-types) |
| Free and Standard plans compared; "For personal projects" | [Static Web Apps plans](https://learn.microsoft.com/en-us/azure/static-web-apps/plans) |
| 25 invited users; IP restrictions and private endpoints need Standard; 100 GB of traffic a month | [Static Web Apps quotas](https://learn.microsoft.com/azure/static-web-apps/quotas) |
| The built-in Entra sign-in allows any Microsoft account; sign-in works on every plan | [Authentication](https://learn.microsoft.com/en-us/azure/static-web-apps/authentication-authorization) |
| Custom sign-in needs Standard; invitations last up to 168 hours; removing a user takes a few minutes | [Custom authentication](https://learn.microsoft.com/en-us/azure/static-web-apps/authentication-custom) |
| Role rules and the 401 redirect | [Configuration](https://learn.microsoft.com/azure/static-web-apps/configuration) |
| Zip deployment takes a URL | [Zip deployment API](https://learn.microsoft.com/en-us/rest/api/appservice/static-sites/create-zip-deployment-for-static-site?view=rest-appservice-2025-03-01) |
| Links signed with Entra ID still work when shared keys are off | [Prevent Shared Key](https://learn.microsoft.com/azure/storage/common/shared-key-authorization-prevent) |
| The latest update check is kept for 7 days | [Update Manager data](https://learn.microsoft.com/azure/update-manager/query-logs) |
| Periodic assessment checks every 24 hours | [Periodic assessment](https://learn.microsoft.com/azure/update-center/periodic-assessment-at-scale) |
| Policy results in Resource Graph | [Policy sample queries](https://learn.microsoft.com/en-za/azure/governance/policy/samples/resource-graph-samples) |
| Update Manager is free for Azure VMs | [Update Manager pricing](https://azure.microsoft.com/en-us/pricing/details/azure-update-management-center/) † |
