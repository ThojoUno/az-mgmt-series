# Episode 8: social posts (draft kit)

Drafts only. Replace `VIDEO_URL` after recording and get approval before posting. Source: the [script](../script.md) and [lab guide](../README.md).

## X/Twitter announcement

A green AMA extension doesn't tell you whether your event arrived. Start with two queries: a recent heartbeat for the VM, then the event you expected. Episode 8 walks through five checks on the existing ALZ workload, without changing it. VIDEO_URL #Azure

## X/Twitter thread

1/ The VM is up. The log isn't there. Before reinstalling Azure Monitor Agent, check the exact VM and workspace. Is everything missing, or just one stream?

2/ No recent AMA heartbeat where you expect one? Check VM power and agent state, then identity, rule associations and network. An extension state is not a data verdict.

3/ A recent heartbeat but no workload event? Start with what the rule collects. Compare the local event with the selector, transform and route. Don't assume the first DCR sends your stream.

4/ The checker reads Azure's inventory. It doesn't run commands on the VM or test ingestion. Use Logs to look for a fresh matching workload row in the intended table.

5/ Episode 8 follows Episodes 6 and 7 on the same Windows and Linux VMs. The fault examples are illustrations; the lab doesn't change policy or break the workload. VIDEO_URL

## LinkedIn post

The VM is running. The event you need isn't in Logs. Reinstalling the agent is a tempting first move, but it doesn't tell you where the event disappeared.

I start with the exact VM and the intended workspace. If a recent AMA heartbeat is missing, I check the agent, identity, rule associations and guest network path. If the heartbeat is fresh but the workload event is absent, I start with the fifth question: did the rule select and route that event?

Episode 8 uses the Windows and Linux workload from Episodes 6 and 7 on the existing Azure landing zone. The checker reads Azure configuration and leaves guest checks and log queries explicit. The final check is a fresh event from that VM in the destination table. A heartbeat on its own doesn't get a pass.

VIDEO_URL

#Azure #AzureMonitor #LogAnalytics

## Pinned comment (YouTube)

Lab guide, checker and queries: https://github.com/ThojoUno/az-mgmt-series/tree/HEAD/episodes/08-silent-vm

Use the existing Episode 6/7 VMs in your approved test tenant. The checker only reads Azure's control plane; open the destination workspace to verify actual data. Next up: patching the existing workload.

## Finalize after recording

- [ ] Replace `VIDEO_URL` and check the chapters in [description.md](../description.md).
- [ ] Link the published Episode 6 and 7 videos. Both precede Episode 8.
- [ ] Use the current thumbnail or a real, redacted screenshot. Label any illustrative result on screen and in the caption.
- [ ] Check signed-out URLs and get approval before posting.
