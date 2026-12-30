# Azure VM Not Reporting to Azure Monitor? Here's the Fix

**Length:** about 11 minutes
**Problem it solves:** the agent is installed, policy is green, and there's still no data. People reinstall the agent and hope.
**Promise:** by the end, you can take any silent VM and find the broken link, in order, without guessing.
**Status:** draft. The code compiles but hasn't been validated against Azure or deployed. Everything marked 🔶 needs a real run. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** the first query. Four VMs: three say Silent, one says Heartbeat. Then the second query, for the application's message. No rows. 🔶

Four VMs. Same agent, same settings. My application logs an error on every one of them, and not one of those errors arrived.

> **Screen:** the Extensions page for each VM, one after the other. "Provisioning succeeded", four times. 🔶

And Azure says all four agents are fine.

Each one is broken in a different way. Reinstalling the agent fixes none of them. So let's find all four, with the same five checks.

## 0:40 The method

> **Screen:** [diagram 1](media/01-five-checks.png). The heartbeat question on top, and five numbered checks in a row: agent, identity, rule, network, data.

For data to arrive, this whole chain has to work. The agent runs. It signs in with an identity. It finds its rule, which tells it what to collect and where to send it. It gets through the network. And the rule has to ask for the data you want.

So check them in that order, and stop at the first break. Everything after a break looks broken too, and it'll waste your afternoon.

But first, one question that cuts the work in half. **Is there a heartbeat?**

If there's a heartbeat, the agent is running, signed in, connected and following at least one rule. Skip straight to the last check. If there isn't, start at the beginning.

## 2:00 Find the silent ones

> **Screen:** `queries/demo.kql`, the first query. Highlight `arg("").Resources`.

You can't find a silent VM by searching the logs, because it isn't in the logs. You need a list of what *should* be there.

This line gets that list from Azure itself. Then I join it to the heartbeats and see who's missing.

> **Screen:** run it. 🔶

VMs 1, 2 and 3 are silent. VM 4 has a heartbeat. Remember that.

## 3:00 VM 1: it can't sign in

> **Screen:** run `./lab/check-vm.sh rg-ep08-silent-vm vm-ep08-1`. 🔶

I've put the checks in a script. It only reads. It doesn't change anything.

**Check one, the agent.** Installed, succeeded. And be careful with that word. It means the extension was downloaded and registered. Microsoft's own docs say it doesn't confirm that the agent is running.

**Check two, the identity.** There's our break. The agent has been told to sign in as `id-ep08-agent`. This VM doesn't have that identity. It has one that belongs to an application.

You can get here by doing the right thing. Say you roll the agent out with Azure Policy. The built-in policy sees that this VM already has an identity of its own, and leaves it alone, so it doesn't break the application. Then it installs the agent anyway.

> **Screen:** the `token request 400` line in the output. 🔶

And from inside the VM, asking for a token fails.

> **Screen:** run the `az vm identity assign` command.

The fix is to add the identity. The application keeps the one it had. But check with whoever owns that application first. If its code asks for "the" identity without saying which, a second one can break it.

## 4:50 VM 2: nobody told it what to do

> **Screen:** run the script for VM 2. 🔶

Agent, fine. Identity, fine. **Check three, the rule.** Nothing is associated.

In Azure Monitor, the rule and the VM are separate things, and an **association** links them. It's easy to miss. An agent with no rule does nothing, and it doesn't complain about it.

> **Screen:** run the association command.

One association. Next.

## 5:50 VM 3: it can't get out

> **Screen:** run the script for VM 3. 🔶

Agent, identity, rule: all fine. In the portal, this VM looks perfect.

**Check four, the network.** You can't see this one from the portal. You have to ask from inside the VM.

The agent needs two doors open. One is the **control** endpoint, where it fetches its rules. The other is the **ingestion** endpoint, where it sends data. Both are plain outbound HTTPS.

> **Screen:** the two Network lines, both BREAK. Then the NSG with `DenyAzureMonitor`. 🔶

Both blocked, by one rule in a network security group.

> **Screen:** delete the rule.

In real life it's usually a firewall. And watch for one more thing: if your firewall inspects HTTPS, the connection test can pass and the agent still fails. Turn inspection off for these endpoints.

## 7:20 Same symptom, three causes

> **Screen:** the `rule files 0` line from VMs 1, 2 and 3, side by side. 🔶

Look at these three together. They all say the same thing: zero rule files. The agent never got its instructions.

No identity, no rule, no network. Three causes, one symptom. That's why you go in order, and why "the folder is empty" is a clue and not an answer.

## 8:00 VM 4: it's working, just not for you

> **Screen:** the third query. Heartbeat rows and a few syslog rows, none from the application. 🔶

Now the sneaky one. VM 4 has a heartbeat. It's sending data. Every check passes.

> **Screen:** the end of the script's output: "none found. Check that the rule collects the data you expect."

**Check five: does the rule ask for the data you want?**

> **Screen:** `dcr-ep08-system-logs`, the syslog data source. Facilities: auth, authpriv, daemon, syslog.

This rule collects operating system messages. My application writes to a different syslog facility, called user. It isn't in the list, so the agent ignores it. That's correct. It's doing what it was told.

> **Screen:** run the second association command.

I'm not going to edit this rule, because other machines might use it. I add a second, small rule next to it.

## 9:20 Prove it

> **Screen:** send the messages again. Cut. The first two queries: four heartbeats, four messages. 🔶

Four heartbeats. And four messages from the application.

That last part matters. Don't stop at the heartbeat. **A heartbeat proves the agent is alive. It doesn't prove you're collecting what you need.** Always finish with the data you were missing in the first place.

## 10:00 Wrap

> **Screen:** [diagram 2](media/02-five-questions.png). The same five checks, with the question to ask under each one.

Is there a heartbeat? If not: agent, identity, rule, network, in that order. If there is, look at what the rule collects.

The script and the lab are in the repo. Point the script at one of your own VMs. It's safe, it only reads.

Next time: patching. Every VM, with policy, on a schedule that doesn't get Patch Tuesday wrong.

---

## Title and thumbnail

- **Title:** Azure VM Not Reporting to Azure Monitor? Here's the Fix
- **Alternative:** Why Is My VM Silent? Find the Break in Five Checks
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). "Why is my VM silent?" above the chain from agent to no data
- **Short:** "Same symptom, three causes", cut from 7:20

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

**The faults**

- [ ] The lab passes a what-if and deploys. All four extensions say Succeeded. If the agent won't install on VM 1 or VM 3, the hook has to change
- [ ] VMs 1, 2 and 3 have no heartbeat, and VM 4 has one
- [ ] No application message arrives from any VM before the fixes
- [ ] VM 1's token request fails, and the status code is 400. Microsoft lists several codes for this, so use the one you see
- [ ] Denying the `AzureMonitor` service tag blocks both endpoints on VM 3
- [ ] Run Command still returns its output on VM 3. It needs outbound 443 to Azure, which the lab leaves open

**The fixes**

- [ ] `check-vm.sh` names the right break on all four VMs
- [ ] `rule files` is 0 on VMs 1, 2 and 3, and more than 0 on VM 4
- [ ] Each fix works by itself. Note how long the data takes, with and without restarting the agent
- [ ] After the fixes, all four VMs send a heartbeat and the application message

**The rest**

- [ ] All three queries run, including the `arg("")` join, which is in preview
- [ ] No subscription IDs, tenant names, workspace IDs or email addresses are visible in any shot. The script prints short names only, but Azure CLI commands print full IDs
- [ ] Recheck the endpoint list in the week you record

## Sources

Checked December 28, 2026.

| Claim | Source |
|---|---|
| Order of checks, heartbeat, `configchunks` on Linux and its three usual causes | [Troubleshoot AMA on Linux](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-linux-vm) |
| "Provisioning succeeded" doesn't confirm that the agent is running; Windows paths and process | [Troubleshoot AMA on Windows](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-troubleshoot-windows-vm) |
| Control and ingestion endpoints, `AzureMonitor` service tag, no HTTPS inspection | [AMA network configuration](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-network-configuration) |
| Identity required, and named in the extension's settings | [AMA requirements](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements) |
| Token request, `msi_res_id` and error codes; a VM with several user-assigned identities has to name one | [Get a token on a VM](https://learn.microsoft.com/en-us/entra/identity/managed-identities-azure-resources/how-to-use-vm-token) |
| Policy skips a VM that has exactly one user-assigned identity, to protect applications | [Assign managed identities with policy](https://learn.microsoft.com/en-us/entra/identity/managed-identities-azure-resources/how-to-assign-managed-identity-via-azure-policy) |
| `arg("")` in Log Analytics, the join hint, and the 1,000-row limit | [Cross-service queries](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/azure-monitor-data-explorer-proxy) |
| Run Command needs outbound 443 to Azure | [Run Command on Linux](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/run-command) |
| Rules and machines are many to many; data doesn't flow through the rule | [DCR overview](https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview) |
