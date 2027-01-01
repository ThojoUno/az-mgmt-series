# Episode 8: Why is my VM not reporting?

The VM is running, but a log you expected isn't in Azure Monitor. Before reinstalling anything, find out whether the VM is silent in the intended workspace or just missing one stream.

This read-only lab follows [Episode 6](../06-ama-dcr/) and [Episode 7](../07-ama-at-scale/). Reuse the same approved Windows and Linux test VMs in their existing workload resource group. ALZ owns the shared Log Analytics workspace, the policy-managed Azure Monitor Agent (AMA), its identity and the baseline data collection rules (DCRs). When Episode 6 adds an events/syslog DCR, it leaves the Linux association in place; Episode 7 adds the Windows association through policy. If the platform or workload doesn't exist yet, return to the owning episode. If an existing VM lacks expected configuration, record that as a finding. Don't create replacement VMs, deploy a parallel monitoring stack or change inherited policy.

[Recording script](script.md) · [Control-plane checker](lab/check-vm.sh) · [KQL queries](queries/demo.kql) · [Visuals](media/) · [Video description](description.md)

**Verification:** The checker has offline tests with a stub Azure CLI. The Episode 8 workflow and queries haven't been run against Azure as part of this rewrite. The sample faults below are illustrations, not current observations.

Follow [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload) in one Bash session. Verify the approved test tenant and subscription using the dedicated `AZURE_CONFIG_DIR`, then keep that profile exported. Use `RG`, `WIN_VM` and `LINUX_VM` for the checker, and the exact VM ARM resource IDs `WIN_ID` and `LINUX_ID` for Logs. Keep real values and populated query copies private.

## Start with the symptom

1. Open **Logs** in the expected baseline workspace from the platform handoff. In a local copy of [demo.kql](queries/demo.kql), replace `REPLACE_WITH_WINDOWS_VM_RESOURCE_ID` with the value of `WIN_ID` and `REPLACE_WITH_LINUX_VM_RESOURCE_ID` with the value of `LINUX_ID`. Paste the full IDs inside the existing quotes, not the shell variable names or guest computer names. Run block 1. It keeps one row per expected VM even when there is no heartbeat. If different rules send to different workspaces, query each relevant workspace separately and label the scope of the result.
2. No recent **AMA** heartbeat in a workspace that should get one? Confirm the time range, VM power and expected destination. Start with questions 1–4. A row that's old or in a different workspace doesn't settle current health.
3. Recent heartbeat in the intended workspace but the expected `Event` or `Syslog` row is missing? Start at question 5. If the rule should collect and route the event, check the rule download and stream-specific path. A heartbeat does not clear those checks.

| # | Question | Evidence to look for |
|---|---|---|
| 1 | Is the agent there and running? | Check power and the AMA extension in Azure. `Succeeded` is provisioning evidence, not proof of a healthy process. A different state is a clue, not proof of silence. Check the guest only if needed. |
| 2 | Can it sign in? | Compare the identity the extension names with the VM's assigned identities. Even a matching ID does not prove token acquisition; look for sign-in errors in guest diagnostics. |
| 3 | Does it have the right rule? | List all associations, including baseline, workload and any endpoint association. Check the expected DCR and its destinations. An association is Azure configuration, not proof of a download. |
| 4 | Can it reach Azure Monitor? | From the guest, check DNS and outbound HTTPS for both configuration and ingestion, using the actual route (including any proxy or private endpoint). |
| 5 | Does the rule collect what you expect? | Match a known source event to the DCR's source selector, stream, transforms, routing and destination table. Query the resulting row, not just `Heartbeat`. |

## Collect control-plane evidence

Use Bash, Azure CLI and `jq`. You need read access to the VM and instance view, extensions, associations and referenced DCRs, plus permission to query the destination workspace tables. After the handoff scope check, run from this episode directory in the same Bash session:

```bash
bash lab/check-vm.sh "$RG" "$WIN_VM"
bash lab/check-vm.sh "$RG" "$LINUX_VM"
```

The checker reads Azure's VM, extension, association and DCR metadata. It compares [AMA's explicit user-assigned identity selector](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements) against the [VM model](https://learn.microsoft.com/en-us/rest/api/compute/virtual-machines/get?view=rest-compute-2025-04-01) without regard to case: `mi_res_id` against a `userAssignedIdentities` key, `client_id` against `clientId`, and `object_id` against `principalId`. If there's no match and the metadata needed to compare is missing, the checker reports `UNKNOWN` rather than a mismatch. A match confirms only the configuration, not guest sign-in or token acquisition.

The checker lists declared DCR destinations; open the DCR's `dataFlows` to find the destination for the **specific** stream. A data collection endpoint (DCE) association is separate from a DCR or table destination. `UNKNOWN` means evidence is incomplete, not that the resource is missing. Exit `0` means the inventory completed, not that the configuration matches or that data is flowing; exit `1` means an Azure read or relevant inventory field was incomplete. The checker doesn't invoke Run Command, request guest tokens, test connectivity or query Logs. Check the VM ID it prints against the corresponding `WIN_ID` or `LINUX_ID`. Redact resource IDs and environment names before sharing the output.

If needed, use your existing approved guest access to read the following on the affected VM. Do not open inbound access, restart the agent or change the route for the demo. For a VM you cannot access, record the guest checks as unknown.

| Evidence | Linux | Windows |
|---|---|---|
| AMA runtime | `systemctl status azuremonitoragent` | Task Manager: look for `MonAgentCore.exe` |
| Rule cache | `/etc/opt/microsoft/azuremonitoragent/config-cache/configchunks/` | `C:\WindowsAzure\Resources\AMADataStore.<vm-name>\mcs\configchunks` |
| Local source | Read the VM's configured syslog or journal for the relevant facility, severity and time | Read **Application** or **System** in Event Viewer for the event ID, level and time |
| Agent errors | Read the relevant lines of `/var/opt/microsoft/azuremonitoragent/log/mdsd.err` | Use the [Windows AMA troubleshooting guide](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm) to collect read-only evidence |

For network evidence, consult the [AMA endpoint list](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-network-configuration). On a public Azure path, that includes the relevant `*.handler.control.monitor.azure.com` configuration endpoints and, where applicable, `<workspace-id>.ods.opinsights.azure.com` for Logs. From the guest on a direct public path, check resolution with `getent ahosts <endpoint>` on Linux or `Resolve-DnsName <endpoint>` on Windows. For a DCE, proxy or Private Link, use the real endpoints and DNS from that configuration rather than treating a public DNS or direct-route probe as authoritative. A successful TCP 443 connection is a clue, not proof that AMA authenticated, fetched its configuration or delivered logs. Check the guest's TLS/proxy/inspection path with the network owner if needed.

## Read the clues without creating the faults

These are representative illustrations. None requires breaking a VM, changing a shared DCR or disabling Azure Policy.

| Illustration | Evidence that separates it from the others | Report it to |
|---|---|---|
| AMA configured for an identity that is not on the VM | Extension explicitly names a user-assigned identity not listed on the VM; look for guest authentication errors | Platform or identity owner |
| Baseline works but workload association is missing | ALZ DCRs and heartbeat are visible, but no association targets the workload DCR ID recorded in the handoff | Episode 7 policy/association owner |
| Guest can't use a required monitoring endpoint | Guest DNS/TLS or AMA errors, correlated with the actual route and endpoints | Network owner |
| Workload association exists but the event isn't selected | Local source is confirmed; the DCR selector or transform excludes it (for example, `user.info` is below the Ep6 threshold or Windows event `999` is filtered) | Workload rule owner; filtering may be intentional |

## Prove the data you expected arrived

Choose an event **known to have occurred locally**, with a recorded UTC time and distinctive text or event ID. For Linux, the Ep6 rule includes facility `user` but only warning and higher; for Windows it includes critical, error and warning events from **Application** and **System**. Check the current deployed selector and transform before choosing the sample. No known qualifying source event means the freshness check is **not verified**, even with a recent heartbeat.

In the intended workspace, run block 2 for Linux (`LINUX_ID`) or block 3 for Windows (`WIN_ID`) with the corresponding VM ID placeholder replaced. Set the observed UTC window and event match values. Change the Event log filter if the known event came from **System**. Set the portal time picker to cover the same window. Compare the returned `TimeGenerated` to the source time and `IngestedAt` (when available) to your agreed delivery window. For a running lab VM, a heartbeat within 10 minutes is a triage example; for workload data, agree a budget before querying (e.g., a matching row within 15 minutes of an observed lab event). These are lab criteria, not Azure guarantees.

**Pass:** recent AMA heartbeat for the VM in the expected baseline workspace, and at least one matching, fresh workload row from that exact VM and occurrence in the expected destination table within the agreed window. **Not proven:** missing or stale rows, an empty time window, missing query access/table, unknown ingestion time when testing delivery latency, or no confirmed source event. A late match proves arrival, not on-time delivery. Record what you observed and hand off the smallest supported finding instead of trying fixes in this lab.

Offline checker tests (no Azure access):

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tests -v
bash -n lab/check-vm.sh
```

## Clean up

Episode 8 creates no Azure resources and changes no policy, VM, DCR or data source. There is nothing to delete. Existing Ep6 VMs, their networking/disks and ALZ log ingestion or retention may still incur charges. Leave the platform and workload in place for the next lesson; use the platform handoff for any separate, approved workload retirement.
