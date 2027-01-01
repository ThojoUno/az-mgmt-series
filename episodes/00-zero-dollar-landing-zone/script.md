# What Does Our Azure Landing Zone Actually Cost?

**Length:** 6–8 minutes. **Placement:** optional, after ALZ and AMBA. **Evidence status:** the read-only recording and its bill comparison still need capture; don't quote an amount until measured.

## 0:00 Hook: price list versus bill

> **Screen:** Cost analysis on the series test subscription, date range and meter visible. Mask subscription IDs.

“How much of this landing zone could I run for zero dollars? I’m not building a second landing zone to find out. I’m looking at the one we already deployed. The price sheet tells me what could cost money. The bill tells me what this specific setup did cost.”

## 0:45 Split the platform and workload

> **Screen:** Group by resource. Contrast the shared platform with the disposable VMs. Show the cost-heavy ALZ options left disabled in episode 4 and compare to the inventory.

“Here’s the first split: platform and workload. Turning off a gateway we don't need isn't the same as turning off every meter. And a VM deployed only to teach monitoring is still a VM the subscription pays for.”

## 2:30 Follow one meter

> **Screen:** Run `queries/logs.kql` in the existing workspace. Show ingestion by data type and the corresponding billing view.

“This query tells me what the workspace received and what was marked billable. It’s not an invoice. These baseline alerts are the ones we deployed through AMBA, plus anything ALZ already owns. Check their actual type and pricing rather than adding a demo alert.”

## 4:15 Guardrails are not a spending cap

> **Screen:** Existing policy assignment, scope and decision; existing budget if available, otherwise Microsoft's budget docs.

“A policy can deny a type of change. It can’t make all uses of an allowed service free. A budget can notify me about spending. It doesn't cap it. If a number here is zero, tell me what scope and dates it describes before relying on it.”

## 6:00 Wrap

“Pick one unexpected meter, trace it back to the resource and the episode that owns it, then decide whether you need it. We didn't deploy or change anything today.”

**Before recording:** capture the dates and coverage of the billing data, and mark tier- or region-specific estimates. Don't imply a zero bill from incomplete or delayed data. [Sources](README.md) checked December 31, 2026; recheck prices at recording time.
