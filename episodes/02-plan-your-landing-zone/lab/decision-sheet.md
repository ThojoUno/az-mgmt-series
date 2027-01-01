# Landing zone decisions — one page

Use names or roles for the worksheet. Fill the **Your decision** column before bootstrap.

```text
Recommended platform layout                 One-subscription series lab
ALZ intermediate root                       ALZ intermediate root
├─ Platform                                 ├─ Platform (groups, no subscriptions)
│  ├─ Management   → management sub         │  ├─ Management
│  ├─ Connectivity → connectivity sub       │  ├─ Connectivity
│  ├─ Identity     → identity sub           │  ├─ Identity
│  └─ Security     → security sub           │  └─ Security
└─ Landing Zones                            └─ Landing Zones
   ├─ Corp                                     ├─ Corp
   └─ Online       → eligible workload sub     └─ Online → lab sub (after logging)
```

Selected branches only. The lab's shared logging resources and workloads are in the same subscription; a separate subscription split is the recommended design. See the [planning guide](../README.md) for the documented small-business minimum and sources.

| Decision | Series lab choice / question | Your decision |
|---|---|---|
| Tenant and starting parent | Dedicated test tenant; inventory what can be affected and record the original parent for rollback | |
| Intermediate root and prefix | Unique short prefix; preserve the accelerator’s hierarchy | |
| Subscription inputs | Same lab subscription for Management, Connectivity and bootstrap; leave Identity and Security unset | |
| Placement and timing | Bootstrap auto-move off; approved move to intermediate root for access; Online on the second platform PR | |
| Primary region and networking | One region; `network_type: none`; no hub, firewall, gateways, Bastion or DDoS plan | |
| Naming | `<type>-<purpose>-<region>` where supported, e.g. `rg-alz-logging-eastus`; note names likely to be hard to change | |
| Logging | Choose region, retention (days), daily cap (GB or deliberately uncapped), and budget check cadence | |
| Access and release | Private Azure DevOps project, repo name distinct from project, hosted job, named plan reviewer and apply approver | |
| Policy and exceptions | No automatic VM Backup or DDoS without an explicit decision; review Defender/Service Health and subnet NSG requirements; record who approves exceptions and expiry | |
| Cost | Ceiling and alert recipient; estimate by service, usage, region, currency and date | |
| Stop conditions | Wrong tenant, affected non-lab resources, unexpected delete or scope, missing approver, or cost outside the agreed ceiling | |

| Tag | Stable value source | Example decision | Your requirement, scope and action |
|---|---|---|---|
| `Owner` | Team name or role | Audit coverage before requiring | |
| `CostCenter` | Approved cost-center code | Add only when an authoritative source is known | |
| `Environment` | Workload declaration (`dev`, `test`, `prod`) | Audit first; agree allowed values | |
| `Workload` | Workload identifier | Require on taggable resources in the isolated workload RG only, if no effective control already covers it | |

Review owner: ______. Decision date: ______. Open decisions that block bootstrap: ______.
