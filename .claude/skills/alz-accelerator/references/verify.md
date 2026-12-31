# Verify a deployment

These checks are read-only unless marked. Confirm the tenant first.

## Inherited policy

The default `az policy assignment list` leaves out inherited assignments, so it can look as if nothing worked. In one tenant, adding `--disable-scope-strict-match` made no difference: both returned 7 assignments, and the API returned 75. Query the API instead:

```bash
az rest --method get --url "https://management.azure.com/subscriptions/<subscription-id>/providers/Microsoft.Authorization/policyAssignments?api-version=2024-04-01" --query "value[].[name,properties.scope,properties.enforcementMode]" --output table
```

Compare the result with the plan: assignments per scope, and the ones left out on purpose.

## Placement and logging

- The subscription's parent is the intended management group.
- The workspace has the intended retention and daily cap.
- The agent identity and three data collection rules exist: VM insights, change tracking and Defender for SQL. None of them collects general Windows event logs or syslog.
- Pipelines have an approval step before they apply.
- The subscription's activity log goes to the new workspace. Policy sets this up, and in one deployment it took more than an hour to appear, so recheck before calling it a failure.

## Prove that monitoring works (creates resources, ask first)

A new VM with no agent is the real test. In our tests, policy alone connected two Linux VMs in about 11 and 12 minutes, and a Windows VM in about 17. Treat those as examples, not limits.

1. Show the what-if and cost, and get approval.
2. Watch for the identity, rule associations, agent extension and then a heartbeat in the workspace. Check for performance data in `InsightsMetrics` too, because a heartbeat alone doesn't prove that the rules work. Trust the data over the extension status, which can stay at "Creating" for several minutes after data arrives.
3. Agree on cleanup. Deallocating a VM stops compute charges, but disks, public IPs and NAT gateways still cost money.

## Reading compliance

- **Not started** means the policy hasn't been evaluated yet, not that it passed.
- VMs created before the assignment are reported, not fixed, until someone runs a remediation task. That changes the VM, so ask first.
- A stopped VM can look non-compliant because its extensions show "Updating". Check before treating it as a missing agent.
- To see compliant and non-compliant resources together, open an individual policy inside the initiative.
