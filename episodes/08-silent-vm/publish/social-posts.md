# Episode 8 — social posts (draft kit)

Drafts for review; nothing posts without the user's approval. Placeholders
`VIDEO_URL` get replaced at publish time. Finalize after the video is
recorded — see the checklist at the bottom.

Source content: `script.md` (five-check method, four broken VMs),
`description.md` (title + paste-ready YouTube description).

## X/Twitter — announcement

The scariest VM in Azure is the silent one: agent installed, extension says
Provisioning succeeded, no data. Five checks find the break, in order. Lab
attached — the check script is read-only and works on your own VMs.
VIDEO_URL #Azure

## X/Twitter — thread (6 posts, each ≤ 280 chars)

1/ The Azure Monitor Agent shows Provisioning succeeded. The VM is silent.
Reinstalling won't fix it.

Here's the five-check method I use on every silent VM. 🧵

2/ Check 0 — is there a heartbeat?

Yes: the agent is installed, signed in, following some rule. Skip to check 5.

No: work checks 1-4 in order and stop at the first break. Never reinstall
first.

3/ Checks 1-2 — agent and identity.

Provisioning succeeded only means the extension was downloaded and registered.
If the agent signs in with an identity its VM doesn't have, it fails with a
token error.

4/ Checks 3-4 — rule and network.

An agent with no DCR association does nothing and never complains. The network
break is invisible from the portal — test from inside the VM: control and
ingestion endpoints, outbound 443.

5/ Check 5 — what does the rule collect?

A VM can have a heartbeat and still miss your logs. If the DCR's syslog
facilities don't include 'user', app logs never leave the VM.

6/ The full lab: four broken VMs in Bicep, plus a read-only check script you
can run on your own Linux VMs.

Repo: https://github.com/ThojoUno/az-mgmt-series/tree/main/episodes/08-silent-vm
Video: VIDEO_URL

Media: attach the thumbnail, or a demo screenshot from the actual lab — the
heartbeat table with the broken VMs showing `none` works well for the hook
post. One real screenshot, never a mock-up.

## LinkedIn post (~1250 chars)

The scariest VM in Azure is the silent one.

The agent is installed. The extension says Provisioning succeeded. The policy
is green. And there's no data.

Most people's first move is to reinstall the agent. It usually doesn't help —
because the break isn't the agent. It's one of five places: agent, identity,
rule, network, or what the rule collects.

In my latest video, four silent VMs, each broken differently, and the same
five checks find every fault:

1. Is there a heartbeat? It cuts the search in half — a silent VM and a VM
   with no data are different problems.
2. Is the extension actually registered? Provisioning succeeded only means the
   package was downloaded.
3. Is the agent signing in with an identity its VM doesn't have? Policy can
   silently skip VMs that already have one — that's the trap.
4. Is there a DCR association? An agent without a rule does nothing and never
   complains.
5. Does the rule collect what you need? A heartbeat proves the agent is alive.
   It doesn't prove your logs left the VM.

The whole method is in the repo: four broken VMs in Bicep, a read-only check
script, and the queries for each step.

VIDEO_URL

If you run Azure estates for clients, this is the troubleshooting method I
reach for first.

#Azure #AzureMonitor #LogAnalytics #MSPTips #DevOps

## Pinned comment (YouTube)

The lab from this video: https://github.com/ThojoUno/az-mgmt-series/tree/main/episodes/08-silent-vm

`check-vm.sh` is read-only, so you can run it on your own Linux VMs. The lab
costs money while it runs — use a test subscription and delete it the same day.

Next up: patching every VM with one policy. What's the weirdest AMA break
you've seen? Drop it below.

## Finalize after recording

- [ ] Replace `VIDEO_URL` in the announcement, thread post 6, and the
  LinkedIn post.
- [ ] Update chapter times in `description.md` to the edited video's times
  (the script's timestamps are planned, not final).
- [ ] Description's "add links to episodes 6 and 7" stays empty until those
  videos exist — episode 8 publishes first by design.
- [ ] Re-run the placeholder scan on the final text before posting.
- [ ] Timing: YouTube live → X within the hour → LinkedIn same day.
- [ ] Record the upload in `docs/upload-strategy.md`'s metrics loop.