# Azure Monitor Agent Explained: DCRs and Associations

**Length:** about 10 minutes
**Promise:** by the end, you can look at any VM and say what it collects, where it goes, and why it might be sending nothing.
**Status:** draft. The lab passes a what-if but has not been deployed. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** VM > Extensions. AzureMonitorWindowsAgent, "Provisioning succeeded". Then Log Analytics, an empty result.

The agent is installed. Azure says it succeeded. And there's no data. Nothing at all.

The agent isn't broken. Nobody told it what to do.

Azure monitoring for VMs has three parts, and people usually only set up one or two of them. Let's build all three, and leave one out on purpose first.

## 0:40 The three parts

> **Screen:** [diagram 1](media/01-missing-association.png). VM with agent on the left, rule in the middle, workspace on the right. The line from VM to rule is missing.

**The agent** runs on the machine. It's the worker. It has no opinions about what to collect.

**The data collection rule**, or DCR, is the instruction sheet: collect this, send it there.

**The association** is the link between one machine and one rule. It's the part people miss, because it's a separate resource and it's easy to overlook in the portal.

One thing to clear up: your data does not flow *through* the rule. The agent downloads the rule, then sends data straight to the destination. The rule is configuration, not a pipe.

> **Screen:** [diagram 2](media/02-connected.png). The same layout, with the data arrow going from VM to workspace and a dashed arrow from rule to VM.

## 2:00 Inside a rule

> **Screen:** `lab/modules/rules.bicep`, the Windows events rule.

Every rule has the same three sections.

**Data sources:** what to collect. Here, System and Application events, warning and above.

**Destinations:** where it can go. Here, one Log Analytics workspace.

**Data flows:** which source goes to which destination. This line joins the two.

And there's a bonus: this `transformKql` line. It filters data before it reaches the workspace. This one drops event 999, which is our pretend noisy event. We'll test that in a minute.

One rule to remember: **the DCR has to be in the same region as its workspace.** Workspaces in two regions means at least two rules.

## 3:30 Many to many

> **Screen:** [diagram 3](media/03-many-to-many.png). Two VMs, three rules, four lines.

We have two machines and three rules. Performance goes to both. Windows events go to the Windows box. Syslog goes to the Linux box.

Count the lines: four associations. Each one is one machine, one rule.

That's why I keep rules small. One giant rule for everything means every machine gets everything, and you pay for it. Small rules can be mixed and matched.

## 4:30 Demo: agent, no association

> **Screen:** terminal. First deployment already finished. Show the resource group.

Everything is here: two VMs, two agents, three rules. Look at the extension: provisioning succeeded.

> **Screen:** open `dcr-ep06-windows-events` > Resources. Empty list.

And here's the problem. The rule has no machines.

> **Screen:** run command on the Windows VM, listing `C:\WindowsAzure\Resources\AMADataStore.*\mcs\configchunks`. The command is step 3 of the [lab guide](README.md#run-the-lab).

You can see it from the machine's side too. This is where the agent keeps the rules it downloads. If this folder is empty or missing, the agent has no instructions. Remember this folder. It's the fastest check there is.

## 6:00 Demo: connect it

> **Screen:** `lab/modules/lab.bicep`, the association resources. Then run the second deployment.

Here's the whole fix. An association sits on the VM and points at a rule. That's it.

> **Screen:** cut to finished. The folder now has files. Then the Heartbeat query.

Now the folder has rules in it, and the machines are checking in.

> **Screen:** run the test event commands, then the Event and Syslog queries.

I created two Windows events: 100 and 999. Only 100 arrived. Our filter dropped 999 before it reached the workspace. When someone asks why the Log Analytics bill is so high, this is one of your best tools.

## 7:45 Three things that catch people out

**Identity.** The agent signs in with a managed identity to fetch its rules. With no identity, it gets no rules. System-assigned is fine for a lab. Microsoft recommends user-assigned for large deployments, and that's what we'll use next episode. Arc servers only support system-assigned.

**Endpoints.** You'll see data collection endpoints, or DCEs, in the docs. You often don't need one. You do for Private Link and for a few data sources, such as Windows Firewall logs.

**Network.** The agent needs outbound HTTPS to Azure Monitor. If your firewall inspects TLS, exclude these endpoints.

## 8:45 What your landing zone already does

> **Screen:** the `Deploy-VM-Monitoring` assignment in the ALZ library.

If you deployed the Azure landing zone accelerator, it already creates rules and associates your VMs by policy. But look at what those rules collect: performance for VM insights, change tracking, and Defender for SQL.

**There are no Windows event logs, and no syslog.** If you assumed the landing zone was collecting your event logs, go and check.

And one more. That assignment sets `enableProcessesAndDependencies` to true. That setting used to install the Dependency Agent. In the current version of the initiative it does nothing, because Microsoft is retiring that agent and the VM insights Map on June 30, 2028. VMs that got the agent earlier can still have it, and we'll look for those in the next episode.

## 9:45 Wrap

Agent, rule, association. If a VM is quiet, ask three questions. Is the agent installed? Is there a rule? Is there a line between them? If all three are fine and it's still quiet, the silent VM video has the full set of checks.

Doing this by hand for two VMs is fine. For two hundred it isn't. Next time, policy does it for us.

---

## Title and thumbnail

- **Title:** Azure Monitor Agent Explained: DCRs and Associations
- **Alternative:** Your Azure VM Agent Is Installed. So Where's the Data?
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). "Agent installed. No data." above a VM and a DCR with the association missing
- **Short:** the 999 event being dropped, as "Cut your Log Analytics bill with one line"

## Check before recording

These need the deployed lab. Change the script if any turn out differently.

- [ ] With no association, `configchunks` is empty or missing on the Windows VM
- [ ] With no association, there is no Heartbeat. Microsoft's docs imply this but don't say it outright
- [ ] Event 100 arrives and event 999 doesn't
- [ ] The Linux test message arrives
- [ ] How long the first data takes. Microsoft says up to 5 minutes; plan the cut around what you see
- [ ] Recheck the ALZ library and the retirement date in the week you record

## Sources

Checked December 22, 2026. The Dependency Agent setting, the `configchunks` folder and the DCR overview were rechecked on December 28, 2026.

| Claim | Source |
|---|---|
| Rule and association definitions, many to many, data doesn't flow through the rule | [DCR overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview) |
| Same region as the workspace, up to 5 minutes for first data | [Collect data from VMs](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/data-collection) |
| Rule sections and `transformKql` | [DCR structure](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-structure) |
| When a DCE is needed | [DCE overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-endpoint-overview) |
| Managed identity guidance, Arc limitation | [AMA requirements](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements) |
| Endpoints and HTTPS inspection | [AMA network configuration](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-network-configuration) |
| `configchunks` folder | [Troubleshoot AMA on Windows](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm) |
| Dependency Agent and Map retirement | [VM insights Map retirement](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/vminsights-maps-retirement) |
| `enableProcessesAndDependencies` is deprecated and unused in version 1.3.0; the ALZ assignment follows `1.*.*` | [Initiative definition](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policySetDefinitions/Monitoring/AzureMonitor_VM_AMA_new.json) |
| What ALZ collects | AVM module `avm/ptn/alz/ama:0.2.0` and [Deploy-VM-Monitoring](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Deploy-VM-Monitoring.alz_policy_assignment.json) |
