# Episode 6: cue sheet

Film the shots in this order, not in the order they appear in the video. Shots 1 to 5 must be done **before** you link the rule. The words are in [script.md](script.md), and the commands are in the [lab guide](README.md).

## Before you film

- [ ] Both VMs have a heartbeat (query 1).
- [ ] The rule is deployed but not linked (lab guide, step 5).
- [ ] "EP06 before the rule" was logged at least five minutes ago (step 6).
- [ ] The terminal shows only `$`, with a large font and a cleared window.
- [ ] Notifications are off.
- [ ] The account menu, address bar and subscription IDs are out of the picture.

For every shot, wait three seconds before you act and hold five seconds on the result.

## Before the link

| Shot | Used at | On screen | Do | Say |
|---|---|---|---|---|
| 1 | 0:00 | VM > Extensions + applications | Rest the pointer on "Provisioning succeeded" | "This VM looks perfectly healthy." |
| 2 | 0:00, 4:30 | Query 2 in Logs | Run it. Point at Heartbeat, then at Syslog with 0 | "There's also an error in its system log right now. And Azure has no idea." |
| 3 | 1:50 | The landing zone's rules, one at a time | Open Data sources on each | "There are no Windows event logs, and no syslog." |
| 4 | 3:15 | `lab/events-rule.bicep` | Scroll slowly: data sources, destinations, data flows, `transformKql` | "Every rule has the same three sections." |
| 5 | 4:30 | `dcr-ep06-events` > Resources | Show the empty list | "This is the mistake. Everything looks finished." |

**Stop. Check that shots 1 to 5 are saved before you go on.**

## Link and test

| Shot | Used at | On screen | Do | Say |
|---|---|---|---|---|
| 6 | 5:30 | `events-association.bicep`, then the terminal | Run the deployment with `ASSOCIATE_RULE=true` (step 8) | "Here's the whole fix." |
| 7 | 5:30 | Terminal | Run step 9. Cut the wait, then point at `10-azuremonitoragent-omfwd.conf` | "Here it took about three minutes." |
| 8, clip 1 | 5:30 | Terminal | Log "keep me" and "drop me", without the third message in step 10. Cut the wait, then hold on both messages | "I'm writing two errors to this machine's own log. One I want to keep, and one is just noise." |
| 9, clip 2 | 5:30 | Query 3 in Logs | Wait five minutes after shot 8. Run it once off camera, then film it | "Just the one. The filter dropped the other before it was stored." |
| 10 | 7:15 | The VM's three rules | Scroll the list once | "That's three associations. Each one is one machine, one rule." |

Run Command can take more than five minutes. Keep recording and cut the wait later.

## Clip 2, step by step

1. Open the workspace > **Logs**, in KQL mode. Close any side panels.
2. Paste query 3. Add `| where TimeGenerated > ago(1h)` as its second line, so older tests don't show.
3. Run it once off camera. Expect one row: "EP06 keep me".
4. Draw the recording box around the query and results only.
5. Start recording and wait three seconds. Select **Run**, then hold five seconds on the result.
6. Stop, save the file, and play it back before you change anything.

## Voice only

Record these over [diagram 1](media/01-missing-association.png), [diagram 2](media/02-connected.png), [diagram 3](media/03-three-rules.png) or a still:

| Used at | Section |
|---|---|
| 0:40 | The three parts |
| 7:15 | Why small rules, over diagram 3 after shot 10 |
| 8:00 | Identity, endpoints and network |
| 9:00 | Wrap |

## Optional: Windows version of clips 1 and 2

The script uses Linux. To show Windows instead, or as a Short:

1. Run step 11 of the lab guide in place of shot 8.
2. Run query 4 in place of query 3. Expect one row: event 100.
