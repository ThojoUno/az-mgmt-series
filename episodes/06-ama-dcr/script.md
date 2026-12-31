# Azure Monitor Agent Explained: DCRs and Associations

**Length:** about 10 minutes
**Promise:** by the end, you can look at any VM and say what it collects, where it goes, and why something might be missing.
**Status:** draft. The Linux and Windows demos worked on a landing zone on December 30, 2026. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** VM > Extensions. AzureMonitorLinuxAgent, "Provisioning succeeded". Then query 2: rows for Heartbeat and InsightsMetrics, 0 for Syslog.

This VM looks perfectly healthy. The agent is installed. It checks in every minute, and I can see its CPU, memory and disk.

There's also an error in its system log right now. And Azure has no idea.

The agent isn't broken. Nobody told it to collect logs.

## 0:40 The three parts

> **Screen:** [diagram 1](media/01-missing-association.png). VM with agent on the left, rule in the middle, workspace on the right. The line from VM to rule is missing.

Azure monitoring for VMs has three parts.

**The agent** runs on the machine. It's the worker. It has no opinions about what to collect.

**The data collection rule**, or DCR, is the instruction sheet: collect this, send it there.

**The association** is the link between one machine and one rule. It's the part people miss, because it's a separate resource and it's easy to overlook in the portal.

One thing to clear up: your data does not flow *through* the rule. The agent downloads the rule, then sends data straight to the destination. The rule is configuration, not a pipe.

> **Screen:** [diagram 2](media/02-connected.png). The same layout, with the data arrow going from VM to workspace and a dashed arrow from rule to VM.

## 1:50 What your landing zone already gives you

> **Screen:** the VM's rules, then each landing zone rule's data sources: `dcr-vmi`, `dcr-ct` and `dcr-mdfcsql`.

I didn't install that agent. Earlier in this series we deployed the landing zone, and its policies did it. They added the agent, gave it an identity, and linked this VM to two rules.

So what do those rules collect? The first one collects performance for VM insights. The second one tracks changes, like new software. There's a third rule for Defender for SQL, and this VM doesn't use it.

**There are no Windows event logs, and no syslog.** If you assumed the landing zone was collecting your logs, go and check.

So we'll add one rule. We won't touch the ones that are there.

## 3:15 Inside the new rule

> **Screen:** `lab/events-rule.bicep`.

Every rule has the same three sections.

**Data sources:** what to collect. Here, Windows System and Application events, and Linux syslog. Warning and above.

**Destinations:** where it can go. We use the workspace the landing zone already gave us. We don't need another one.

**Data flows:** which source goes to which destination.

And there's a bonus: this `transformKql` line. It filters data before it's stored. This one drops a message that says "drop me", which is our pretend noise. We'll test that in a minute.

One rule to remember: **the DCR has to be in the same region as its workspace.** Workspaces in two regions means at least two rules.

## 4:30 Demo: the rule exists, and nothing happens

> **Screen:** open `dcr-ep06-events` > Resources. Empty list.

I've deployed the rule, and it has no machines. This is the mistake. Everything looks finished.

> **Screen:** the "before the rule" message in the VM's own syslog. Then query 2, with 0 for Syslog.

Here's an error on the machine. I waited more than five minutes, and it never reached the workspace. The heartbeats did.

## 5:30 Demo: connect it

> **Screen:** `lab/modules/events-association.bicep`. Then run the deployment with `ASSOCIATE_RULE=true`.

Here's the whole fix. An association sits on the VM and points at a rule. That's it.

> **Screen:** cut. Run Command output showing `10-azuremonitoragent-omfwd.conf` in `/etc/rsyslog.d`.

The agent picks up its rules on its own schedule. Here it took about three minutes. When this file appears, the agent has turned on syslog forwarding by itself.

> **Screen:** clip 1. Paste the two messages, cut the wait, then show both in the machine's log.

I'm writing two errors to this machine's own log. One I want to keep, and one is just noise. Run Command can take a few minutes, so I'll skip ahead.

And both messages are in the log on the machine. Now let's see which one Azure kept.

> **Screen:** clip 2. Query 3, with only "EP06 keep me".

Just the one. The filter dropped the other before it was stored.

There were two ways to keep noise out here. The log level stops the machine from sending it at all. The filter drops it on the way in. When someone asks why the Log Analytics bill is so high, start with those two.

Use the level first. Filtering isn't always free: if a filter drops more than half of what arrives, Microsoft charges for processing the part above half.

## 7:15 Why small rules

> **Screen:** the VM's three rules in a list.

This VM now follows three rules: two from the landing zone, and ours. That's three associations. Each one is one machine, one rule.

That's why I keep rules small. I added logs without editing anything the landing zone owns, so its next update won't overwrite my work.

## 8:00 Three things that catch people out

**Identity.** The agent signs in with a managed identity to fetch its rules. With no identity, it gets no rules. The landing zone uses one shared, user-assigned identity, which is what Microsoft recommends for large deployments. Arc servers only support system-assigned.

**Endpoints.** You'll see data collection endpoints, or DCEs, in the docs. You often don't need one. You do for Private Link and for a few data sources, such as Windows Firewall logs.

**Network.** The agent needs outbound HTTPS to Azure Monitor. If your firewall inspects TLS, exclude these endpoints.

## 9:00 Wrap

Agent, rule, association. If something is missing, ask three questions. Is the agent installed? Does any rule ask for this data? Is there a line between them? If all three are fine and it's still missing, the silent VM video has the full set of checks.

I linked this VM by hand. For two hundred, you wouldn't. Next time, policy links our rule the same way it links the landing zone's.

---

## Title and thumbnail

- **Title:** Azure Monitor Agent Explained: DCRs and Associations
- **Alternative:** Your Azure VM Agent Is Installed. So Where's the Data?
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). "Agent installed. No data." above a VM and a DCR with the association missing
- **Short:** "EP06 drop me" being dropped, as "Cut your Log Analytics bill with one line". Mention the 50% rule
- **Review the thumbnail:** it was made for the first version, where the workspace was empty. Now heartbeats and performance arrive, and only the logs are missing

## Check before recording

**Tested on December 30, 2026**, with one Linux and one Windows VM that landing zone policy had connected:

- [x] A message logged before the link never reached the workspace, while heartbeats did
- [x] The agent turned on syslog forwarding by itself, about 3 minutes after the link (one measurement)
- [x] "EP06 keep me" arrived in all three runs, after 34 seconds, 52 seconds and 3 minutes
- [x] "EP06 drop me" never arrived, and neither did an info-level message
- [x] Windows gave the same result: only event 100 arrived, after just under 3 minutes. An event logged before the link, event 999 and an information event didn't
- [x] Run Command took from 20 seconds to more than 5 minutes, so cut the wait

**Still to do:**

- [ ] Redraw or drop [diagram 3](media/03-many-to-many.png). It shows separate Windows, performance and syslog rules, which the lab no longer has
- [ ] Film clips 1 and 2 again at full size
- [ ] Recheck the ALZ library in the week you record

## Sources

Checked December 22, 2026. The DCR overview was rechecked on December 28, and the syslog, DCR structure and transformation pages on December 30.

| Claim | Source |
|---|---|
| Rule and association definitions, many to many, data doesn't flow through the rule | [DCR overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview) |
| Same region as the workspace, up to 5 minutes for first data | [Collect data from VMs](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/data-collection) |
| Syslog collection, and the forwarding file the agent adds | [Collect Syslog events](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/data-collection-syslog) |
| Rule sections and `transformKql` | [DCR structure](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-structure) |
| Charge when a filter drops more than 50% (waived for Analytics tables when Microsoft Sentinel is enabled) | [Transformations](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-transformations) |
| When a DCE is needed | [DCE overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-endpoint-overview) |
| Managed identity guidance, Arc limitation | [AMA requirements](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements) |
| Endpoints and HTTPS inspection | [AMA network configuration](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-network-configuration) |
| What ALZ collects (also read from the deployed rules) | AVM module `avm/ptn/alz/ama:0.2.0` and [Deploy-VM-Monitoring](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Deploy-VM-Monitoring.alz_policy_assignment.json) |
