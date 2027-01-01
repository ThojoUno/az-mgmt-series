# Episode 22: video description

Publication on hold until the access guard and assessment status are verified.

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab, above all the bill and the lock. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.

## Title

Build a Free Daily Patch Report for Your Azure VMs

## Description

```text
Which of your servers are missing security updates today? If you have to sign in to three places to answer that, let's fix it.

In this draft a small PowerShell runbook reads the latest available assessment and policy data once a day and publishes one web page: what's missing, what failed policy, and which machines nobody has checked. It's built on Azure's always-free limits. And because that page is also a shopping list for an attacker, we lock it with an app registration and a group, then try to break in.

You'll learn how to:
- Ask Azure Resource Graph about updates and policy in one go
- Tell "nothing missing" from "nobody looked"
- Publish a web page from a runbook with no stored password
- Lock a free App Service site to one Entra group
- Make a script refuse to publish when the lock is missing

CHAPTERS
0:00 The question nobody can answer
0:40 The plan, and what's free
1:50 Three queries
3:15 Not checked isn't good news
4:00 Two locks: tenant and group
5:30 Lock first, data second
6:40 Run it
7:30 Try to break in
9:00 What free doesn't give you
10:00 The bill
10:30 Wrap

TRY IT
Lab guide, Bicep and runbook:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/22-free-estate-report
Use a test subscription. The report lists every VM in it.

MICROSOFT DOCS
App Service sign-in with Entra: https://learn.microsoft.com/azure/app-service/configure-authentication-provider-aad
Bicep for Entra apps and groups: https://learn.microsoft.com/graph/templates/overview-bicep-templates-for-graph
Update Manager data: https://learn.microsoft.com/azure/update-manager/query-logs

#Azure #PowerShell #AzureUpdateManager
```
