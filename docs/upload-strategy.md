# Upload strategy — THOJOTECH

**Status: proposal — review in PR comments. Channel: youtube.com/@thojotech**

Channel state at time of writing (2026-12-28): joined Jun 2022, 3 subscribers,
1 video, 352 views total. The single video is a 21-second clip with an empty
description, filed under "People & Blogs." Everything below is a relaunch plan
from that baseline.

## Positioning

One line for the About section: *"Practical Azure platform engineering — from
an MSP operator who breaks things in production and fixes them on camera."*

Two content engines, both proven in this niche (see Market notes):

1. **Fix videos** — symptom-first troubleshooting, 8–12 min, search traffic.
2. **Series episodes** — "Empty Tenant → Managed Landing Zone" arc, 15–25 min,
   retention traffic via the playlist.

Differentiation vs. the big channels (Savill's encyclopedic breadth): depth
through real deployments, MSP operations angle, and the **"Break it" section**
in every episode — showing failures is what competitors skip.

## Week 0 — packaging (before any new upload)

- [ ] **Rescue the orphan clip.** Don't delete it — 352 views proves topic pull.
  - Category → Science & Technology.
  - Description: keyword paragraph + playlist link + repo link + pinned comment
    pointing at the series.
  - Decide when episode 3 (bootstrap and pipelines) is recorded: replace the clip
    with a proper video, or keep it as the series' teaser Short.
- [ ] Channel banner: series name + tagline. About text with keywords:
  Azure, landing zone, Azure Monitor, Update Manager, Bicep, MSP.
- [ ] Create the series playlist "Empty Tenant → Managed Landing Zone"
  (empty for now; episodes drop in as published).
- [x] **Upload mechanism: decided — the user uploads.** The agent supplies the
  complete kit per episode (title, description, chapters, tags, thumbnail
  text, pinned comment, X thread, LinkedIn post); the user records, narrates
  and uploads in YouTube Studio. No API client or browser automation needed.

## Release order — ALZ first

Publish the core lessons in order, **1 through 13**, as specified in the [series outline](series-outline.md). Record the read-only preview (1) after 11. Do not publish a downstream lab before viewers can reproduce its ALZ prerequisites; deploy or verify AMBA in 10 before tuning its alerts.

| Order | Episode | Angle |
|---|---|---|
| 1 | Finished environment | Read-only outcome preview, recorded after 11 |
| 2–5 | Plan, bootstrap, deploy, verify | Reproducible ALZ accelerator path; title each video for the problem it solves |
| 6–8 | Telemetry, monitoring at scale, silent VM | One platform and workload; keep 8 symptom-first for search and link to its prerequisites |
| 9–11 | Patch rings, AMBA, tuning | Own schedule assignment and alerting in separate lessons |
| 12–13 | Onboarding and Day 2 | Reuse the same platform; verify inheritance and operation |
| Optional after 11 | 0 and 22 | Billing inspection (0); data-only reporting extra (22), on hold pending verification |

Use shorts and the read-only episode 1 preview for early discovery. Do not use a standalone deployment to bypass the order. Every description links to its prerequisite and the next lesson. Use symptom-first titles where useful even though the lab is not standalone.

## Cadence and format

- **Biweekly, fixed slot** (proposed: Tuesdays 7am PT). Consistency beats
  frequency; record in batches, release on schedule.
- **Length**: 8–12 min for fixes; 15–25 min for series builds; **chapters on
  every video** (mandatory for builds — deployment videos in this niche run
  30–40 min with chapters and perform).
- **Shorts**: one per episode, 30–60 s, cut from the hook (the outline already
  lists short-cut ideas per episode). Post 2–3 days after the video, linking it.
- **Premieres** for arc episodes once there are regular viewers; community-tab
  polls for Track topics once ~50 subs exist.

## SEO conventions (every upload)

- Title ≤ 60 chars, keyword first; symptom first for fixes. Series part number
  goes in the description, not the title.
- Description template:
  1. Hook line (what you'll be able to do after watching)
  2. `Series playlist: <link>` + `Lab code: <repo link>`
  3. Chapters with timestamps
  4. Sources with date checked (per AGENTS.md)
  5. 3 hashtags: #Azure #LandingZone #AzureMonitor
- Category Science & Technology; tags: Azure, landing zone, Azure Monitor,
  AMA, Update Manager, Bicep, MSP, Azure Policy.
- Pinned comment on every video: repo link + "next episode" link.

## Cross-platform funnel

YouTube live → X thread within the hour → LinkedIn same day (see
`azure-series-studio` skill, references/publisher.md). Repo link in every
description doubles as the GitHub funnel — the public lab code is a differentiator
vs. faceless channels.

## Metrics loop

- Weekly 10-min review: retention curve (watch the first 30 s — cut intros that
  lose viewers), CTR, traffic sources (search vs. suggested vs. external).
- Scout digest (cron: Mondays) feeds topic selection — recurring pain first.
- Quarterly: double down on the winning format; if fixes outperform, produce
  more fixes between arc episodes.
- Milestones: 100 subs → research monetization; 1K → memberships/sponsors.
  Optimize for the first 10 episodes, not for these numbers.

## Market notes (checked 2026-12-28)

- Troubleshooting format validated: "Azure Monitor Agent NOT Ingesting Logs &
  No Heartbeat? REAL FIX!" (~10 min, active channel) — AMA/DCR pain is a
  recurring search topic, matching episodes 6–8.
- Deployment format validated: "AZURE VIRTUAL DESKTOP - LANDING ZONE
  ACCELERATOR - FULL DEPLOYMENT" (~37 min, chaptered, playlist-linked,
  Jan 2026) — AVD accelerator content has an audience (Track B, episode 17).
- Explainer format validated: "Azure Landing Zones - Simply Explained"
  (~16 min, plain-English episode series, Aug 2026) — good benchmark for the
  ep 6–7 explainer angle.
- AI Landing Zone accelerator content is being produced by Microsoft's own
  channels (Microsoft Mechanics, Jun 2026) — Track B episode 19 should
  differentiate with MSP multi-tenant governance, not another overview.
