# Episode 22: video description

Before you publish:

- Replace the chapter times. These are the planned times from the script, not the edited video.
- Check the text against the deployed lab, above all the bill and the lock. The script's [Check before recording](script.md#check-before-recording) list isn't done yet.
- Open the repo links while signed out.

## Title

Build a Free Daily Patch Report for Your Azure VMs

## Description

```text
Which of your servers are missing security updates today? If you have to sign in to three places to answer that, let's fix it.

In this video a small PowerShell runbook checks every VM once a day and publishes one web page: what's missing, what failed policy, and which machines nobody has checked. It runs inside Azure's always-free limits, apart from a tiny storage charge. And because that page is also a shopping list for an attacker, we lock it before any data goes near it, and then try to break in.

You'll learn how to:
- Ask Azure Resource Graph about updates and policy in one go
- Tell "nothing missing" from "nobody looked"
- Publish to Static Web Apps from a runbook, without the CLI or a stored secret
- Lock a free site to the people you invite
- Decide when free isn't good enough

CHAPTERS
0:00 The question nobody can answer
0:40 The plan, and what's free
1:50 Three queries
3:15 Not checked isn't good news
4:00 Lock first, data second
5:40 The catch: runbooks can't run the CLI
7:00 Run it
7:45 Try to break in
9:00 What's wrong with free
10:10 The bill
10:40 Wrap

TRY IT
Lab guide, Bicep and runbook:
https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/22-free-estate-report
Use a test subscription. The report lists every VM in it.

MICROSOFT DOCS
Static Web Apps sign-in: https://learn.microsoft.com/azure/static-web-apps/authentication-authorization
Static Web Apps plans: https://learn.microsoft.com/azure/static-web-apps/plans
Update Manager data: https://learn.microsoft.com/azure/update-manager/query-logs

#Azure #PowerShell #AzureUpdateManager
```
