# From empty to governed: what a workload inherits

**Length:** about 4 minutes. **Film after episode 11; publish before episode 2.** Use the completed environment. No deployment, induced outage, or notification test in this episode. Screen first, camera small or off.

## 0:00 Hook — one VM, four answers

> **Screen:** Open the workload VM's heartbeat in the shared workspace, then show its place in the management group tree. Use a real query result from the completed lab.

If this VM stops reporting, can we tell who will hear about it? Can we show what patches it, or even which rules apply to it? Let's follow one VM and answer those questions without changing a thing.

## 0:30 Placement — where the rules come from

> **Screen:** Management groups: ALZ root > Landing Zones > Online > lab subscription. Then Policy: show one actual inherited assignment and read its scope.

It's where the subscription sits, not the name of the VM, that gives it these inherited guardrails.[2][14]
The accelerator creates the hierarchy and its baseline. We don't rebuild it in every lab.

## 1:15 Monitoring — prove that data arrived

> **Screen:** Open the agent extension, DCR associations, then `Heartbeat` for this VM. Show a performance row if available; label any older capture with its time window.

The landing zone supplied the workspace, the agent identity, and the baseline rules. Policy can connect an eligible VM to that setup. That association tells the agent what to collect; the row in the workspace tells me it actually sent something.[11][12]
Later we add only what the baseline doesn't collect for our demo: Windows events and Linux syslog.

## 2:05 Patching — assessment is not installation

> **Screen:** Update Manager: periodic assessment alongside the actual maintenance configuration or assignment. If using a completed update run, show its own timestamp and distinguish it from the current view.

ALZ turns on assessment for eligible machines. That's a check for missing updates, not a maintenance window.[17]
The series adds the patch rings and their schedules separately. If the schedule is all we can show today, don't call it a successful patch run.

## 2:50 Alerting — rule, alert, notification

> **Screen:** Show the work from episodes 10 and 11: an AMBA rule and its routing. Use an existing alert instance or notification from that episode if evidenced. Otherwise show configuration and say an alert firing or delivery has not been demonstrated.

AMBA supplies the baseline alerts. We tune the thresholds and where alerts go; we don't write another copy of the same rule. A configured alert isn't proof that someone got paged.[32][35]

## 3:40 Wrap

Where does it live? What is it sending? When is it patched? Who gets the alert? Keep those questions handy. Next we decide what the platform must do before running the accelerator.

**Before recording:** Match each screen to the same workload where possible; clearly label earlier evidence or a different machine. Use the [preview checklist](lab/preview-checklist.md). The tested ALZ platform run is in the [series outline](../../docs/series-outline.md); patch-run, AMBA firing and notification shots require evidence from the completed episodes. This script is not a report of a new deployment.

Sources checked December 31, 2026.

## Sources

[2] https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/resource-org-management-groups — Management groups and subscriptions

[11] https://learn.microsoft.com/en-us/azure/azure-monitor/agents/azure-monitor-agent-overview — Azure Monitor Agent

[12] https://learn.microsoft.com/en-us/azure/azure-monitor/data-collection/data-collection-rule-overview — Data collection rules

[14] https://learn.microsoft.com/en-us/azure/governance/policy/concepts/assignment-structure — Policy assignment properties

[17] https://learn.microsoft.com/en-us/azure/update-manager/assessment-options — Azure Update Manager periodic assessment

[32] https://learn.microsoft.com/en-us/azure/azure-monitor/alerts/alerts-overview — Azure Monitor baseline alerts overview

[35] https://github.com/Azure/azure-monitor-baseline-alerts — AMBA repository
