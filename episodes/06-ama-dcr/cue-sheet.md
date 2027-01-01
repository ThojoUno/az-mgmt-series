# Episode 6: cue sheet

Film the before shots **before** creating the single Linux association. Steps refer to the [lab guide](README.md); keep the [platform handoff](../../docs/platform-handoff.md) private where it contains your real values.

## Before you film

- [ ] The approved Windows and Linux VMs from [Select the existing workload](../../docs/platform-handoff.md#select-the-existing-workload) have fresh baseline data in the shared workspace (query 1 with both full VM IDs).
- [ ] Inventory both VMs' effective collectors and confirm there is no equivalent or overlapping collection. Reuse existing coverage rather than filming a duplicate deployment.
- [ ] Capture the Linux marker in its journal and check the existing workspace **before** creating the extra rule. If the marker arrives, stop the lab deployment.
- [ ] After the approved rule-only deployment, `dcr-ep06-events` exists and neither VM is associated.
- [ ] Notifications are off. Hide the account menu, address bar, real VM and resource group names, IDs, and CLI profile path in the recording.

## Before the link

| Shot | Used at | On screen | Action |
|---|---|---|---|
| 1 | 0:00 | Linux VM > Extensions, then query 1 | Show AMA and fresh baseline data. |
| 2 | 0:00, 4:30 | Linux journal, then query 2 | Show the local error and the missing marker in Logs, or that Syslog isn't present yet. |
| 3 | 1:50 | Inherited monitoring policy and baseline DCRs | Show what the ALZ rules actually collect on this workload. |
| 4 | 3:15 | `lab/events-rule.bicep` | Show sources, shared workspace destination, streams and transforms. |
| 5 | 4:30 | `dcr-ep06-events` > Resources | Show neither VM attached. |

Save these shots before proceeding.

## Link and test

| Shot | Used at | On screen | Action |
|---|---|---|---|
| 6 | 5:30 | Terminal or DCR Resources list | Create exactly one link under Linux; show Windows is still absent from this rule. |
| 7 | 5:30 | Terminal | Show the forwarding file if useful; cut the wait and avoid treating it as ingestion proof. |
| 8, clip 1 | 5:30 | Linux journal | Write `keep me`, `drop me`, and optionally `too quiet` with the same run tag; show the local messages. |
| 9, clip 2 | 5:30 | Shared workspace Logs | After the keeper arrives and ingestion settles, show only the keeper matched query 2 for that run. |
| 10 | 7:15 | Linux VM's rule list | Point out inherited links versus the single new link. |

## Voice only

Record the three parts over [diagram 1](media/01-missing-association.png) and [diagram 2](media/02-connected.png). Use [diagram 3](media/03-three-rules.png) for the example with several associations. Do not create a Windows link for a bonus shot; Windows is the missing association Episode 7 remediates. Keep the VMs, DCR and Linux link for that episode.
