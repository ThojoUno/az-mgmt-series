# Read-only preview checklist

Use the video or an already completed lab. Mark configuration and outcome separately. If a screen or historical result is missing, mark it **not observed** rather than inferring it.

| Question | What would count as evidence? | Seen / not observed | Build episode |
|---|---|---|---|
| Where is the workload? | Subscription under Online, plus one applicable policy and its assignment scope | | 4–5 |
| Is the agent connected and sending data? | Extension, DCR association and `Heartbeat` for the same VM and time window | | 6–8 |
| Who checks for updates? | Periodic assessment setting or assessment result | | 5, 9 |
| When are patches installed? | Maintenance assignment; actual Update Manager history if claiming a completed run | | 9 |
| What detects and routes the issue? | AMBA rule, alert instance if fired, and separately a notification if received | | 10–11 |

No changes, resources or cleanup. Continue to the [planning lab](../../02-plan-your-landing-zone/README.md).
