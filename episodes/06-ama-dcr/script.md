# Azure Monitor Agent Explained: DCRs and Associations

**Length:** about 10 minutes
**Promise:** by the end, you can look at any VM and say what it collects, where it goes, and why something might be missing.
**Status:** draft. The earlier manual Linux and Windows filter tests worked on December 30, 2026; the revised one-link flow is checked offline only. See [Check before recording](#check-before-recording) and the [platform handoff](../../docs/platform-handoff.md).

## 0:00 Hook

> **Screen:** Selected Linux VM > Extensions. AzureMonitorLinuxAgent, then query 1 for baseline data and query 2 for the missing run marker. Use the full VM IDs in the queries, but hide real names and IDs on screen. If the Syslog table doesn't exist yet, say so.

This VM looks perfectly healthy. The agent is installed. It checks in every minute, and I can see its CPU, memory and disk.

There's also an error in its system log right now. And it isn't in our workspace.

The agent isn't broken. None of the rules linked to this VM asked for syslog.

## 0:40 The three parts

> **Screen:** [diagram 1](media/01-missing-association.png). VM with agent on the left, rule in the middle, workspace on the right. The line from VM to rule is missing.

Azure monitoring for VMs has three parts.

**The agent** runs on the machine. It's the worker. It has no opinions about what to collect.

**The data collection rule**, or DCR, is the instruction sheet: collect this, send it there.

**The association** is the link between one machine and one rule. It's the part people miss, because it's a separate resource and it's easy to overlook in the portal.

One thing to clear up: your data does not flow *through* the rule. The agent downloads the rule, then sends data straight to the destination. The rule is configuration, not a pipe.

> **Screen:** [diagram 2](media/02-connected.png). The same layout, with the data arrow going from VM to workspace and a dashed arrow from rule to VM.

## 1:50 What your landing zone already gives you

> **Screen:** inherited `Deploy-VM-Monitoring`, then the existing rule sources from the handoff. Show the approved Windows and Linux VMs in the same group from [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload), with names and IDs hidden.

I didn't install that agent. Earlier in this series we deployed the landing zone, and its policies did it. They added the agent, gave it an identity, and linked this VM to two rules.

So what do those rules collect? In this landing zone, the first one collects performance for VM insights. The second one tracks changes, like new software. The platform also has a Defender for SQL rule; check which rules actually apply to the VM you're showing.

**On these verified lab VMs**, no existing rule collects the Windows Application/System events or the Linux syslog messages we're about to show. Compare every linked rule's sources, filters, and destinations first. If a rule or another collector already covers the signal, reuse it. If we can't establish coverage, stop.

Only for the confirmed gap will we add a rule, using the existing agent, identity, and workspace.

## 3:15 Inside the new rule

> **Screen:** `lab/events-rule.bicep`.

Every rule has the same three sections.

**Data sources:** what to collect. Here, Windows System and Application events, and Linux syslog. Warning and above.

**Destinations:** where it can go. We use the workspace the landing zone already gave us. We don't need another one.

**Data flows:** which source goes to which destination.

And there's a bonus: this `transformKql` line. It filters data before it's stored. This one drops a message that says "drop me", which is our pretend noise. We'll test that in a minute.

One rule to remember: **the DCR has to be in the same region as its workspace.** Workspaces in two regions means at least two rules.

## 4:30 Demo: confirm the gap before changing anything

> **Screen:** the run-tagged “before association” message in the VM's journal. Compare query 1 with query 2 for the same run tag. Capture this before creating the rule.

Here's an error on the machine and a fresh heartbeat in the workspace. The message isn't there. The inventory also shows no matching collector. If the marker is already arriving, don't add the rule; show the existing collector instead.

> **Screen:** after approved deployment of the extra rule, open `dcr-ep06-events` > Resources in `rg-ep06-events-rule`. Neither lab VM is listed yet.

Here's the extra rule with no machines linked. The rule alone won't collect anything from these VMs.

## 5:30 Demo: connect it

> **Screen:** the [lab guide's association command](README.md#3-link-linux-only-then-prove-the-filter). Point out the Linux VM and DCR variables, then confirm the single new link without showing the real IDs.

Here's the whole fix. An association sits on the VM and points at a rule. I'm linking only Linux. Windows keeps its existing ALZ collection and we'll link this same rule to it next time.

> **Screen:** cut. Run Command output showing `10-azuremonitoragent-omfwd.conf` in `/etc/rsyslog.d`.

The agent needs time to pick up the rule. On this Ubuntu image the file is a forwarding check, not proof Azure received the new logs.

> **Screen:** clip 1. Paste the two messages, cut the wait, then show both in the machine's log.

I'm writing two errors to this machine's own log. One I want to keep, and one is just noise. Run Command can take a few minutes, so I'll skip ahead.

And both messages are in the log on the machine. Now let's see which one Azure kept.

> **Screen:** clip 2. Query 2, with the same run tag. Expect only “EP06 keep me”. Show the actual result before narrating it.

Just the one. The filter dropped the other before it was stored.

There were two ways to keep noise out here. The log level stops the machine from sending it at all. The filter drops it on the way in. When someone asks why the Log Analytics bill is so high, start with those two.

Use the level first. Filtering isn't always free: if a filter drops more than half of what arrives, Microsoft charges for processing the part above half.

## 7:15 Why small rules

> **Screen:** the Linux VM's rule list, then [diagram 3](media/03-three-rules.png). Example: the landing zone's two rules in gray, ours in blue.

Each association is one machine, one rule. In this example the Linux VM follows the two landing-zone rules it had before, plus one we just added.

That's why I keep rules small. I added logs without editing anything the landing zone owns, so its next update won't overwrite my work.

## 8:00 Three things that catch people out

**Identity.** The agent signs in with a managed identity to fetch its rules. With no identity, it gets no rules. The landing zone uses one shared, user-assigned identity, which is what Microsoft recommends for large deployments. Arc servers only support system-assigned.

**Endpoints.** You'll see data collection endpoints, or DCEs, in the docs. You often don't need one. You do for Private Link and for a few data sources, such as Windows Firewall logs.

**Network.** The agent needs outbound HTTPS to Azure Monitor. If your firewall inspects TLS, exclude these endpoints.

## 9:00 Wrap

Agent, rule, association. If something is missing, ask three questions. Is the agent installed? Does any rule ask for this data? Is there a line between them? If all three are fine and it's still missing, the silent VM video has the full set of checks.

I linked one Linux VM by hand. For two hundred, you wouldn't. Keep both VMs and this rule. In Episode 7, policy adds only this missing link to Windows. The ALZ baseline stays as it is.

---

## Title and thumbnail

- **Title:** Azure Monitor Agent Explained: DCRs and Associations
- **Alternative:** Your Azure VM Agent Is Installed. So Where's the Data?
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). “Heartbeat yes. Guest logs no.”
- **Short:** "EP06 drop me" being dropped, as "Cut your Log Analytics bill with one line". Mention the 50% rule

## Check before recording

**Prior test, December 30, 2026**, with one Linux and one Windows VM that landing zone policy had connected. These timings are historical, not expected timings for the revised path:

- [x] A message logged before the link never reached the workspace, while heartbeats did
- [x] The agent turned on syslog forwarding by itself, about 3 minutes after the link (one measurement)
- [x] "EP06 keep me" arrived in all three runs, after 34 seconds, 52 seconds and 3 minutes
- [x] "EP06 drop me" never arrived, and neither did an info-level message
- [x] Windows gave the same result: only event 100 arrived, after just under 3 minutes. An event logged before the link, event 999 and an information event didn't
- [x] Run Command took from 20 seconds to more than 5 minutes, so cut the wait

**Still to do:**

- [ ] Film clips 1 and 2 again at full size
- [ ] Verify the revised sequence: exact resource IDs, Linux-only link, fresh keeper, Windows still unlinked from the Episode 6 rule
- [ ] Recheck the ALZ library in the week you record

## Sources

Original source checks: December 22–30, 2026. Association, DCR-region and syslog docs rechecked December 31, 2026. Run Command and Kusto comparison syntax checked January 1, 2027.

| Claim | Source |
|---|---|
| Rule and association definitions, many to many, data doesn't flow through the rule | [DCR overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview) |
| DCR in the same region as the destination workspace | [Create or edit a DCR](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-create-edit) |
| Single association scoped to a target VM and pointing at a DCR ID | [DCR associations](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-associations) and [Azure CLI reference](https://learn.microsoft.com/en-us/cli/azure/monitor/data-collection/rule/association) |
| Run a marker command on the selected VM | [Azure CLI Run Command reference](https://learn.microsoft.com/en-us/cli/azure/vm/run-command?view=azure-cli-latest) |
| Match whole VM resource IDs without depending on capitalization | [Kusto `in~`](https://learn.microsoft.com/en-us/kusto/query/in-operator?view=microsoft-fabric) and [Kusto `=~`](https://learn.microsoft.com/en-us/kusto/query/equals-operator?view=microsoft-fabric) |
| Syslog collection, and the forwarding file the agent adds | [Collect Syslog events](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/data-collection-syslog) |
| Rule sections and `transformKql` | [DCR structure](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-structure) |
| Charge when a filter drops more than 50% (waived for Analytics tables when Microsoft Sentinel is enabled) | [Transformations](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-transformations) |
| When a DCE is needed | [DCE overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-endpoint-overview) |
| Managed identity guidance, Arc limitation | [AMA requirements](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements) |
| Endpoints and HTTPS inspection | [AMA network configuration](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-network-configuration) |
| What ALZ collects (also read from the deployed rules) | AVM module `avm/ptn/alz/ama:0.2.0` and [Deploy-VM-Monitoring](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Deploy-VM-Monitoring.alz_policy_assignment.json) |
