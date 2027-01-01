# Roadmap expansion proposal

**Status: proposal — discuss in PR comments before anything is scheduled.**

Episodes 1–13 (the core arc: empty tenant → governed, monitored, patched
landing zone) stay as they are in `series-outline.md`. This document proposes
three additional tracks the brand needs, to be slotted in *after* the core arc.
Episodes 0 and 22 are optional extras after the ALZ/AMBA platform is in place; they use none of these numbers. No additional track redeploys an ALZ- or AMBA-owned component.

## Track A — Observability depth

Extends episodes 10–11 (AMBA) for viewers who want monitoring they actually use.

| # | Episode | Viewer ends up with |
|---|---|---|
| 14 | Log Analytics you actually use | KQL, the tables that matter, retention that doesn't cost a fortune |
| 15 | Metrics and workbooks | Dashboards people look at; first look at Application Insights |
| 16 | Alerting beyond AMBA | Activity log, scheduled query and metric alerts, with routing people act on |

## Track B — Workload accelerators

The landing zone is a platform; these episodes put real workloads on it.

| # | Episode | Viewer ends up with |
|---|---|---|
| 17 | Azure Virtual Desktop accelerator | The AVD landing zone deployed, prerequisites and what the accelerator gives you |
| 18 | AVD on your landing zone | Scaling plans, session hosts, and monitoring AVD health |
| 19 | Azure AI Landing Zone | AI services under the same governance, with monitoring for what AI does |

## Track C — MSP operations

The differentiator for a Microsoft Managed Service Provider audience.

| # | Episode | Viewer ends up with |
|---|---|---|
| 20 | Monitoring many tenants | Cross-subscription views, per-customer isolation, cost showback |
| 21 | Security bulletin runbook | Triage a CVE against your landing zone in 30 minutes |

## Sequencing notes

1. **Core arc first**, in the release order in [series-outline.md](series-outline.md).
2. Track A slots naturally after 11: alert tuning leads straight into
   alerting beyond AMBA.
3. Track B needs test-tenant capacity (an AVD host for 17–18). Check
   `private/handoff.md` before promising either episode publicly.
4. Track C reuses the observability tooling, so it lands after Track A.
5. "Later" items (aumAccelerator v2 walkthrough, Enterprise Policy as Code)
   stay out of the numbered plan until demand proves otherwise.

## Verification status

Product states claimed above (AVD accelerator availability, AI Landing Zone
preview/GA status) have **not** been checked against Microsoft Learn yet. The
scout's first digest should verify each before Track B episodes are scheduled.
