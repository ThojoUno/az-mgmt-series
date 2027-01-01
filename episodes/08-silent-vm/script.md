# Azure VM Not Reporting? Five Checks Before You Reinstall AMA

**Length:** about nine minutes.

**Status:** recording draft. The checker has passed offline fixture tests. The revised walkthrough and KQL are not yet verified against the live workload. Keep observed results separate from illustrations.

## 0:00 The missing event

> **Screen:** Open the workload-event query in the expected destination workspace, with environment names and IDs redacted. Run it during rehearsal. Use an on-screen card marked **Illustration** for any empty result not observed in the rehearsal.

The VM is running. You know it logged an event, but you can't find that event in Azure Monitor. Before reinstalling the agent, I want to know which problem I've got. Is the VM quiet in this workspace, or am I just missing that one kind of data?

We're using the same approved Windows and Linux VMs selected in Episode 6 and reused in Episode 7. The landing zone already owns the shared workspace, the policy-managed agent, its identity and the baseline rules. In the workload-rule walkthrough, Episode 6 links the events and syslog rule to Linux, and Episode 7 uses policy to link it to Windows. We'll verify the handoff, not set up monitoring again.

## 0:45 Two symptoms, different first checks

> **Screen:** [Symptom-first diagram](media/01-five-checks.png), then [query 1](queries/demo.kql). Show the placeholder version; in the private query copy, replace `REPLACE_WITH_WINDOWS_VM_RESOURCE_ID` with the exact ARM ID from `WIN_ID` and `REPLACE_WITH_LINUX_VM_RESOURCE_ID` with the one from `LINUX_ID`. Highlight `Category`, `_ResourceId`, `LastHeartbeat` and the workspace picker. Hide real names and IDs.

Start with a recent Azure Monitor Agent heartbeat for the exact VM in the workspace that should get it. The query starts with the two resource IDs, not the log rows. That way it still shows a VM when its heartbeat is absent.[1][2][9]

No recent heartbeat here? Check the workspace and time range, then work through the agent, identity, rules and network. A heartbeat from yesterday is no help if the VM stopped reporting this morning.

If the heartbeat is fresh but the event isn't there, start at question five: what does the rule actually collect and where does it send it? A heartbeat shows that AMA telemetry arrived in that workspace. It doesn't tell me that this stream made it. I can come back to rule download or connectivity if the workload route still doesn't add up.

## 2:00 Agent and identity

> **Screen:** Off camera, confirm the approved test tenant and subscription using the dedicated `AZURE_CONFIG_DIR` from [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload). In that same Bash session, run the [checker](lab/check-vm.sh) as shown in the [lab guide](README.md): `bash lab/check-vm.sh "$RG" "$WIN_VM"` and `bash lab/check-vm.sh "$RG" "$LINUX_VM"`. Check the printed VM IDs against `WIN_ID` and `LINUX_ID`. Show actual power and extension fields with names and IDs obscured. Label the prior `Creating` example **Historical observation**, not a claim about this run.

**One: is the agent there and running?** The checker reads the VM's Azure model and instance view. `Succeeded` means the extension provisioned; it doesn't tell you whether the process is healthy.[1]

The other direction is a trap, too. In an earlier series run, the workspace had heartbeat data while the extension still said `Creating`. Read those two facts together; don't let the status column overrule the logs.

If the heartbeat is missing and I have approved access, I check the AMA service on Linux or the agent process on Windows. The checker doesn't log in to either VM.[1][2]

**Two: can it sign in?** If the AMA extension names a user-assigned identity by resource ID, client ID or object ID, the checker compares that ID with the corresponding field on the VM model.[3] If the model doesn't give us enough information to compare, that's unknown, not a mismatch.

> **Screen:** **Illustration:** agent names identity A; VM lists app identity B. Keep it separate from actual checker output.

An app identity on the VM doesn't tell me that the identity the agent asked for is there. A match is only configuration evidence. For an actual sign-in failure, I would look for guest authentication errors and send the findings to the platform owner. I'm not swapping identities to make the point.

## 3:40 Rules and destinations

> **Screen:** Show the actual complete association list (or call out `UNKNOWN`). Point to an inherited baseline DCR and the workload DCR recorded in the handoff, if present. Open the workload DCR and trace its `dataFlows` alias to a destination. Mask resource names and IDs.

**Three: does it have the right rule?** A VM can follow more than one rule. The checker lists its associations and every readable DCR's declared destinations. The DCR is configuration; data doesn't pass through the DCR resource itself.[4][7][8]

Say the baseline rule is linked, but the Events DCR isn't. That's an illustration. It could explain a heartbeat with no events, and it points me toward the owner of that workload association, not to a new agent install.

Even when the rule is there, the first workspace in the output isn't necessarily where your stream goes. Read the data flow for the event you need. An association doesn't prove the agent downloaded the rule, either. If I can get onto the VM through approved access, I can look for its parsed configuration in the agent cache.[1][2][4]

## 5:00 Guest network path

> **Screen:** Label the network example **Illustration — no rule or firewall changed**. Show “fetch configuration” and “send telemetry” as separate paths. Show a real guest diagnostic only if collected through approved access.

**Four: can it reach Azure Monitor?** The Azure inventory stops at the guest boundary. I care about the route the agent uses to fetch configuration and the route it uses to send data. Check DNS and outbound HTTPS from that VM, with its proxy or private endpoint in mind. A successful check from my laptop doesn't tell me what the VM can reach.[5]

A TCP probe that reaches port 443 doesn't test authentication or delivery. Look for DNS and TLS errors or a mismatch between the agent's configured route and the endpoint you probed. Microsoft lists the endpoints and calls out HTTPS inspection for them.[5]

## 6:15 What the rule collects

> **Screen:** Open the Episode 6 rule. Highlight the Linux facility and levels, then the Windows event XPath and transform. Mark any sample missing row **Illustration**.

**Five: does the rule collect what I expect?** Take the Linux case. Episode 6's rule does include the `user` facility, but it starts at warning. A `user.info` message can be in the guest's log and correctly absent in the workspace. On Windows, the example transform drops event 999 even when the event otherwise matches the selector. What looks like a fault at the table can be a filter doing its job.

Before I blame a filter, I check that the event really occurred and that this is the rule the VM is supposed to follow. Then I trace the source selector, transform and stream route to the destination table.[4][8]

## 7:35 Verify the data you needed

> **Screen:** Run block 2 for Linux (`LINUX_ID`) or block 3 for Windows (`WIN_ID`) only with a known source event, UTC time and the matching full ARM ID in place of the placeholder. Show the matching columns and actual result, with names and IDs redacted. If the event isn't known or no fresh row appears, show **Workload delivery not verified**.

I finish with two pieces of evidence: a recent AMA heartbeat in the baseline workspace and a fresh matching workload row in the expected `Event` or `Syslog` table.[9][10][11]
Same VM, same event, right time window. Compare the source time with the row's timestamp and with ingestion time if you're checking a delivery budget. A late row is evidence of arrival, but it's not proof that the data arrived on time.[6]

If I don't know that the event happened, zero rows can't tell me where it went. I record what I know, leave the VM alone and hand it off with the workspace, VM, time range and the missing evidence.

## 8:40 Recap

> **Screen:** [Five questions card](media/02-five-questions.png). Link the [lab guide](README.md) and [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload).

Look for a recent heartbeat first. If you don't have one where you expect it, start with agent, identity, rules and network. If you have one but still can't find the event, start with the rule and the data. In either case, the answer to “did this workload log arrive?” is a matching row in Logs, not a green icon.

Next episode: patch the existing workload without rebuilding the landing zone.

## Title and thumbnail

- **Title:** Azure VM Not Reporting? Five Checks Before You Reinstall AMA
- **Thumbnail:** [PNG](media/thumbnail.png) · [SVG source](media/thumbnail.svg)
- **Short:** “Creating” and a fresh heartbeat can coexist. Use the historical footage only if available and label it as such.

## Check before recording

- [ ] Confirm the test tenant, subscription, approved VM pair and actual workspace with [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload). Verify Ep7's association, rather than assuming policy has applied.
- [ ] Rehearse the checker against both existing VMs. Read redacted outputs and compare associations and destinations with the portal. Leave unknown permissions or missing runtime evidence explicit.
- [ ] Rehearse each KQL block in the intended Log Analytics workspace with a private query copy. Replace the VM ID placeholders with the values of `WIN_ID` and `LINUX_ID`, confirm the query window and record the source event and delivery window. If either OS has no known source event, don't claim it passed.
- [ ] Label all examples not observed in the rehearsal. Use older footage only as historical evidence. Don't manufacture an outage or change the shared platform to recreate a shot.
- [ ] Review the endpoint list again. Redact subscription, tenant, workspace and identity IDs, usernames and any sensitive event or network details. Keep the content full screen.

Microsoft Learn checked December 31, 2026. The prior `Creating` observation is recorded in the [series outline](../../docs/series-outline.md); it is not a result of the Episode 8 rewrite.

## Sources

[1] https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm
[2] https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm
[3] https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements
[4] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview
[5] https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-network-configuration
[6] https://learn.microsoft.com/en-us/azure/azure-monitor/logs/data-ingestion-time
[7] https://learn.microsoft.com/en-us/rest/api/monitor/data-collection-rule-associations/list-by-resource?view=rest-monitor-2024-03-11
[8] https://learn.microsoft.com/en-us/rest/api/monitor/data-collection-rules/get?view=rest-monitor-2024-03-11
[9] https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/heartbeat
[10] https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/event
[11] https://learn.microsoft.com/en-us/azure/azure-monitor/reference/tables/syslog
