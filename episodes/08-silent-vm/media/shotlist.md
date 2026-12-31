# Episode 8 shot list

Maps every screen direction in `script.md` to a frame, its source and who produces it.
Studio reads this to build the deck; Capture updates Status as frames land.
A frame is done when its asset is committed and the privacy scan passed.

**Who**

- **Team** — Hermes: rendered from repo files, or from read-only test-tenant
  queries and CLI output (no credentials handled by the agent).
- **Joe** — portal views in his logged-in session. Never captured with
  agent-handled credentials.
- **Live** — recorded during the OBS demo, not pre-produced.

**Source**

- SVG — themed diagram, authored and rendered by the team.
- CLI / KQL — command or query output, rendered as a terminal-styled frame
  or a result table. Commands must be reproducible from `lab/` and
  `queries/`.
- Portal — a portal page. CLI alternatives are noted where they exist.

| # | Script section | Frame | Source | Who | Status |
|---|---|---|---|---|---|
| 1 | 0:00 Hook | Query 1 result: four VMs, three Silent, one Heartbeat | KQL (`queries/demo.kql`, query 1) | Live; team can pre-render a scrubbed table | open |
| 2 | 0:00 Hook | Query 2 result: no EP08 message rows | KQL (`queries/demo.kql`, query 2) | Live; team can pre-render | open |
| 3 | 0:00 Hook | Extensions page for each VM: "Provisioning succeeded", four times | Portal | Joe | open |
| 4 | 0:40 The method | Diagram 1: the heartbeat question over the five checks | SVG (`media/01-five-checks.svg`) | Team | done |
| 5 | 2:00 Find the silent ones | `demo.kql` editor frame, `arg("").Resources` highlighted | Code render from repo file | Team | open |
| 6 | 2:00 Find the silent ones | Query 1 executed: VMs 1-3 Silent, VM 4 Heartbeat | KQL | Live; same result as #1 | open |
| 7 | 3:00 VM 1 | `check-vm.sh rg-ep08-silent-vm vm-ep08-1` output: agent ok, identity BREAK | CLI | Team | open |
| 8 | 3:00 VM 1 | `inside.sh` output: `token=400` | CLI | Team | open |
| 9 | 3:00 VM 1 | `az vm identity assign` command frame | CLI (command display) | Team | open |
| 10 | 4:50 VM 2 | `check-vm.sh` for vm-ep08-2: agent and identity ok, rule BREAK | CLI | Team | open |
| 11 | 4:50 VM 2 | Association command and its result | CLI | Team | open |
| 12 | 5:50 VM 3 | `check-vm.sh` for vm-ep08-3: both Network lines BREAK | CLI | Team | open |
| 13 | 5:50 VM 3 | NSG showing the `DenyAzureMonitor` deny rule | Portal; CLI alternative `az network nsg show` | Joe | open |
| 14 | 5:50 VM 3 | NSG rule delete command frame | CLI (command display) | Team | open |
| 15 | 7:20 Same symptom | `rule files 0` line from VMs 1, 2 and 3, side by side | CLI composite | Team | open |
| 16 | 8:00 VM 4 | Query 3 result: heartbeats and syslog rows, no EP08 rows | KQL (`queries/demo.kql`, query 3) | Team pre-render or Live | open |
| 17 | 8:00 VM 4 | Script ending: "none found. Check that the rule collects the data you expect." | CLI (`check-vm.sh` on vm-ep08-4) | Team | open |
| 18 | 8:00 VM 4 | `dcr-ep08-system-logs` page: syslog facilities auth, authpriv, daemon, syslog | Portal; CLI alternative `az monitor data-collection rule show` | Joe | open |
| 19 | 8:00 VM 4 | Second association command frame | CLI (command display) | Team | open |
| 20 | 9:20 Prove it | Queries 1 and 2 after the fixes: four heartbeats, four messages | KQL | Live (the demo payoff) | open |
| 21 | 10:00 Wrap | Diagram 2: the five checks with the question under each | SVG (`media/02-five-questions.svg`) | Team | done |

The thumbnail (`media/thumbnail.png`) exists; the publisher checks it
against the YouTube rules (1280x720, under 2 MB).

## Notes for Capture

- **Tenant access:** the test tenant CLI login on Neo has expired. Team-produced
  CLI and KQL frames need a fresh `az login` for the test tenant first (see
  `private/handoff.md`). Every CLI frame stays read-only.
- **IDs in output:** Azure CLI prints full resource IDs. Scrub or crop every
  CLI and KQL frame before it is committed; the script's own check list flags
  this too.
- **Lab state:** the four exemptions must hold and the lab must be in its
  designed state (associations only on VMs 1, 3 and 4) immediately before
  recording. Re-run the association list on all four VMs right before.
- **Live frames:** #1, #2, #6, #20 and the demo sequence around them are
  captured during recording on the Mac; nothing to pre-produce unless a clean
  static version helps the edit.
