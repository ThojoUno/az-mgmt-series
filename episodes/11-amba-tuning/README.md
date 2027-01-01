# Episode 11: Tune the baseline without adding another alert

[Script](script.md) · [Episode 10](../10-amba-baseline/README.md) · [Platform handoff](../../docs/platform-handoff.md)

**Status:** draft; the update and delivery exercise has not been run in Azure. Start from episode 10's actual AMBA deployment and receiver. Do not create another copy of its rule, action group or notification pipeline.

1. Record the selected rule, owner, signal and scope, its original threshold and routing. Select a separate unaffected control signal with an existing route. If the test estate has no separate patch alert, use another existing alert; don't deploy a patch alert just for a control.
2. Change one threshold through the owning AMBA configuration for the pinned release. Before changing routing, state the exact target and whether the intended behavior is suppression or adding an action group. Inspect existing alert processing rules; a broad rule can affect unrelated alerts.
3. Save the original parameters in the owning repository. Review the diff and preview, and apply only the approved change. Confirm the evaluated rule settings after policy reconciliation. Don't edit a managed rule underneath its policy if that would be overwritten.
4. Verify behavior with a named test target and an unrelated control. Distinguish no alert, alert fired but suppressed, and notification delivered. If only configuration and receiver tests were possible, mark live behavior unproven.
5. Restore the original settings through the owning configuration if this was a demonstration only. Record the final desired state and proof in the private handoff for workload onboarding.

Sources: [AMBA-ALZ deployment and configuration](https://azure.github.io/azure-monitor-baseline-alerts/patterns/alz/HowTo/deploy/Introduction-to-deploying-the-ALZ-Pattern/), [Azure Monitor alert processing rules](https://learn.microsoft.com/en-us/azure/azure-monitor/alerts/alerts-processing-rules).
