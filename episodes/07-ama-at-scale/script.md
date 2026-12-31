# Onboard Azure VMs to Azure Monitor with Azure Policy

**Length:** about 11 minutes
**Problem it solves:** installing the agent and connecting rules by hand doesn't scale, and assigning a policy doesn't fix the VMs you already have.
**Promise:** by the end, new VMs set up their own monitoring, and you know how to bring the old ones into line.
**Status:** draft. The code compiles but hasn't been validated against Azure or deployed. Everything marked 🔶 needs a real run. See [Check before recording](#check-before-recording).

## 0:00 Hook

> **Screen:** the coverage query result. Two rows. `vm-ep07-new`: identity yes, agent Succeeded, 2 rules. `vm-ep07-old`: no, blank, blank. 🔶

Two servers. Same resource group, same policy, same afternoon.

One set up its own monitoring. The other has nothing: no agent, no rules, no data.

The policy isn't broken. The only thing that matters here is which one was created first. Most people find that out months later, when they go looking for logs that were never collected.

So let's do this properly: make new VMs onboard themselves, then go back for the old ones.

## 0:40 What we're automating

> **Screen:** [diagram 1](media/01-three-empty-slots.png). A VM with three empty slots: identity, agent, rule.

A monitored VM needs three things.

**An identity**, so the agent can sign in. **The agent**, which does the collecting. And **an association** to a data collection rule, which tells the agent what to collect and where to send it.

Miss any one of them and you get silence.

By hand, that's three steps per VM. For two VMs it's fine. For two hundred, you'll miss some.

> **Screen:** [diagram 2](media/02-policy-fills-slots.png). The same layout. Azure Policy appears above, connected to all three slots, and they fill in.

Azure Policy can do all three. The effect is called **deploy if not exists**. It looks at a VM, asks "is the agent there?", and if it isn't, it deploys it.

## 1:40 Two identities, two jobs

> **Screen:** [diagram 3](media/03-two-identities.png). Left: `id-ep07-policy` under the policy. Right: `id-ep07-agent` on two VMs.

This is the part that confuses people, because there are two identities and they do completely different jobs.

**The agent's identity goes on the VMs.** The agent uses it to sign in and fetch its rules. Make one and share it. If every VM has its own, you create and delete a lot of identities in Entra ID for no benefit.

**The policy's identity never touches a VM.** Policy uses it to do the installing, so it needs permission to change VMs.

> **Screen:** `lab/main.bicep`, the `policyRoles` variable.

Here are its permissions. Five roles, and they're the same five the Azure landing zone accelerator uses for this job.

Here's a trap. Assign this policy in the portal, and the portal grants the roles for you. Assign it from code, and **nobody does**. The assignment looks healthy, and every deployment it tries fails.

> **Screen:** `lab/modules/foundation.bicep`, the two identity modules, one after the other.

## 3:10 The assignment

> **Screen:** `lab/policy.bicep`, the first module.

You don't need to write any policy. Microsoft has a built-in initiative, which is just a bundle of policies. This one adds the identity, installs the agent on Windows and Linux, and connects one rule.

Two settings matter.

**Bring your own identity: true.** Otherwise policy creates its own identities, one for each subscription and region.

**Restrict to subscription: false.** That gives you one central identity for every subscription. Leave it on true, and policy also puts a delete lock on the identity. That needs an even more powerful role, and it'll surprise you at cleanup time.

> **Screen:** scroll to the second and third modules.

The initiative takes exactly one rule. I want more: Windows events on Windows, syslog on Linux. So I assign the association policy again, once for each extra rule.

That's the pattern to remember. **One initiative for the plumbing, then one small assignment per extra rule.**

> **Screen:** run the policy deployment. Cut to finished.

One warning. A new assignment takes about five minutes to apply. Create a VM straight away and policy can miss it.

## 5:00 Demo: a new VM

> **Screen:** `lab/vm.bicep`, the VM module. Highlight the comment.

Here's an ordinary VM. No identity, no agent, no rule. I deploy it and I don't touch it again.

> **Screen:** run the deployment. Then the VM's Identity page, user-assigned tab. On-screen label: real elapsed time. 🔶

The identity shows up first. Policy checks for that as soon as the VM is ready.

> **Screen:** VM > Extensions. `AzureMonitorLinuxAgent`. On-screen label: real elapsed time. 🔶

Then the agent, a bit later. That policy waits ten minutes by default, so don't panic when it isn't there straight away.

> **Screen:** the rules' Resources pages, showing `vm-ep07-new`. Then the Heartbeat query. 🔶

And it's connected to two rules: performance and syslog. It's reporting, and all I did was create a VM.

## 6:40 Demo: the VM you already had

> **Screen:** Policy > Compliance > the initiative. `vm-ep07-old`, non-compliant. 🔶

Now the older one. Policy knows about it. It says non-compliant, right there.

And it will keep saying that, every day, without fixing it. **Policy acts when a VM is created or updated. For everything else, it only reports.**

To fix existing VMs, you create a remediation task. And there's a catch: one task fixes one policy, not the whole initiative. So you need several.

> **Screen:** `lab/remediate.sh`, the four lines at the bottom.

I do them in this order. Identity first, because the agent is set up to sign in with it. Then the agent. Then the rules.

> **Screen:** run it. Cut to finished, then the coverage query again. Both rows are full. 🔶

Same result as the new VM. It just had to be asked.

If you have hundreds of VMs, start with one resource group. A task fixes up to 500 resources by default, ten at a time.

## 8:20 Compliant doesn't mean reporting

> **Screen:** [diagram 4](media/04-identity-trap.png). A VM with one identity, `app-identity`. Its agent wants `id-ep07-agent`. 🔶

Here's the one that catches careful people.

Say a VM already has a user-assigned identity, because an application uses it. Just that one, and no system-assigned identity either. The policy sees that and **leaves the VM alone**, on purpose. Adding a second identity can break apps that rely on there being only one.

That's sensible. But the next policy still installs the agent, and tells it to sign in with *your* identity, which isn't on that VM.

So you can have an agent that's installed, a policy that's green, and no data. 🔶

> **Screen:** `queries/coverage.kql`, the second query.

This query finds them. It compares the identity each agent expects with the identities its VM really has. The fix is to add the agent's identity to that VM yourself, after you check with whoever owns the app.

Green means the policy's conditions were met. It doesn't mean data is arriving.

## 9:30 If you have a landing zone

> **Screen:** the `Deploy-VM-Monitoring` assignment in the ALZ library.

If you ran the Azure landing zone accelerator, you already have this. Same initiative, same identity setup, assigned to your platform and landing zone management groups.

So don't assign it twice. What you're missing is the extra rules, because that assignment only connects the performance rule for VM insights. Add your event log and syslog rules the way we just did.

> **Screen:** highlight `enableProcessesAndDependencies: true`.

You'll also see this setting, switched on. It used to install the Dependency Agent, which Microsoft is retiring on June 30, 2028. In the current version of the initiative it's marked deprecated, and it does nothing. Set it to false anyway, so nobody wonders.

What it won't do is clean up. VMs that got the Dependency Agent earlier still have it, and there's a query in the repo that finds them.

## 10:30 Wrap

> **Screen:** [diagram 5](media/05-both-complete.png). Both VMs, with all three slots filled.

New VMs: policy handles them. Existing VMs: remediate, identity first. And check for data, not just for green.

So today, open Policy, find your monitoring assignment, and look at the non-compliant list. Those VMs aren't waiting for policy. They're waiting for you.

And if the agent is there, the rule is there, policy is green, and there's still no data, watch the silent VM video. It finds the break in five checks.

Next time: alerts. The data is arriving, so let's get told when something breaks, with Azure Monitor Baseline Alerts.

---

## Title and thumbnail

- **Title:** Onboard Azure VMs to Azure Monitor with Azure Policy
- **Alternative:** Two Azure VMs, One Policy. Only One Is Monitored.
- **Thumbnail:** [thumbnail.png](media/thumbnail.png). "One policy. One silent VM." above a monitored new VM and a silent old one
- **Short:** "Compliant doesn't mean reporting", cut from 8:20

## Check before recording

Nothing below has been proven in a real deployment. Change the script if any turn out differently.

**The main demo**

- [ ] All three templates pass validation and a what-if
- [ ] The five accelerator roles are enough for the identity policy. Its definition lists Contributor and User Access Administrator, which are broader
- [ ] The new VM gets the identity, agent and both rules with no help. Note how long each takes for the on-screen labels
- [ ] The identity arrives before the agent. The policy definitions suggest it: one runs after provisioning, the other after the default 10 minutes
- [ ] The older VM is marked non-compliant and stays untouched
- [ ] `remediate.sh` finishes, and both VMs send a heartbeat
- [ ] Whether adding the identity to the older VM counts as an update and makes policy do the rest by itself. If so, say it, and expect later tasks to fix nothing

**The identity trap at 8:20**

- [ ] The agent on a VM whose only identity is one other user-assigned identity really sends nothing. Leave the system-assigned identity off, because with both the policy adds yours as normal. Microsoft documents that the policy skips the VM. The rest is worked out from the policy definitions. The lab doesn't build this case, so test it on a throwaway VM or soften the wording. Diagram 4 says "Data: none", so change it too if this turns out differently
- [ ] All three Resource Graph queries run and return what the comments say

**The rest**

- [ ] Cleanup leaves no role assignments or policy assignments behind
- [ ] Your tenant has version 1.3 or later of the initiative: `az policy set-definition show --name 924bfe3a-762f-40e7-86dd-5c8b95eb09e6 --query metadata.version`
- [ ] No subscription IDs, tenant names or email addresses are visible in any shot
- [ ] Recheck the ALZ library and the retirement date in the week you record

## Sources

Checked December 28, 2026.

| Claim | Source |
|---|---|
| Built-in initiatives install the agent, assign the identity and connect a rule; existing VMs need remediation | [Use Azure Policy to install the agent](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-policy) |
| User-assigned identity for large deployments, and why | [AMA requirements](https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-requirements) |
| The policy skips VMs that already have exactly one user-assigned identity; one identity per subscription and region if you don't bring your own | [Assign managed identities with policy](https://learn.microsoft.com/en-us/entra/identity/managed-identities-azure-resources/how-to-assign-managed-identity-via-azure-policy) |
| Only the portal grants roles automatically; one remediation task per policy | [Remediate non-compliant resources](https://learn.microsoft.com/en-us/azure/governance/policy/how-to/remediate-resources) |
| 500 resources and 10 parallel deployments by default | [Remediation task structure](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/remediation-structure) |
| Acts on create and update only; 10-minute default delay | [deployIfNotExists effect](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/effect-deploy-if-not-exists) |
| About five minutes for a new assignment to apply | [Get compliance data](https://learn.microsoft.com/en-us/azure/governance/policy/how-to/get-compliance-data) |
| Remediation works with `DoNotEnforce`; minor versions update by themselves | [Assignment structure](https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure) |
| Creating a lock needs Owner, User Access Administrator or similar | [Lock resources](https://learn.microsoft.com/en-us/azure/azure-resource-manager/management/lock-resources) |
| Initiative contents, version 1.3.0, deprecated Dependency Agent setting | [Initiative definition](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policySetDefinitions/Monitoring/AzureMonitor_VM_AMA_new.json) |
| Delete lock, and the skip when the VM's only identity is one user-assigned identity | [Identity policy definition](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Managed%20Identity/VM_UAI_DINE.json) |
| Agent and Map retirement on June 30, 2028 | [VM insights Map retirement](https://learn.microsoft.com/en-us/azure/azure-monitor/vm/vminsights-maps-retirement) |
| What ALZ assigns, and its settings | [Deploy-VM-Monitoring](https://github.com/Azure/Azure-Landing-Zones-Library/blob/main/platform/alz/policy_assignments/Deploy-VM-Monitoring.alz_policy_assignment.json) |
| The five roles ALZ grants | [Accelerator template](https://github.com/Azure/alz-bicep-accelerator/blob/main/templates/core/governance/mgmt-groups/landingzones/main.bicep) |
