# Episode 10: Add or verify baseline alerts with AMBA

[Script](script.md) · [Platform handoff](../../docs/platform-handoff.md)

**Status:** deployment and delivery have not been rehearsed for this series. Start with read-only inventory; any change needs a release-specific preview and approval. There is no second alerting template in this repository.

## 1. Find the owner before changing an alert

Use the test scope from the handoff. In **Azure Policy → Assignments**, include inherited assignments. In **Azure Monitor → Alerts → Alert rules**, inventory the same scope. Check **Action groups** and **Alert processing rules** as well. Save a private row for each selected signal: resource/target scope, condition, owning policy/initiative, rule ID, action group, and intended receiver. Include Service Health if ALZ already owns it.

- **Already covered by AMBA:** verify the existing assignment and reuse its rule and routing. Go to step 3; don't deploy again.
- **Already covered by ALZ or another approved owner:** leave it there. Select a different, genuinely missing rule. Do not create an overlapping rule to make the video work.
- **Rule missing at a scope AMBA already owns:** change only the owning release configuration or existing assignment and reuse its routing. Don't rerun an upstream default rollout on that scope.
- **No AMBA owner and coverage is missing:** identify the rule in the upstream ALZ pattern for the version you intend to use. If that release can't exclude an overlapping rule while adding the missing one, stop at the inventory and revise the rollout scope/configuration before proceeding.

## 2. Preview the official path for missing coverage

Use the [AMBA-ALZ deployment guide](https://azure.github.io/azure-monitor-baseline-alerts/patterns/alz/HowTo/deploy/Introduction-to-deploying-the-ALZ-Pattern/) for the existing ALZ hierarchy. Record the exact release, deployment method and selected scopes in the private handoff. Don't substitute a second workspace, temporary broad notification rule, or hand-built copy of a baseline alert. Review defaults, role grants, exclusions, receiver, resource changes and billable rules. Keep real IDs and addresses out of commits and preview footage. Apply only the approved change; where policy must remediate existing resources, target the applicable existing assignment and approved lab scope.

## 3. Prove rule, signal and delivery separately

1. Find one intended rule on the existing workload and confirm its owner, target and enabled state. If you use a heartbeat rule, first confirm recent data for the VM in the intended ALZ workspace.
2. Test the existing action group if supported for the receiver. This proves the notification channel, not the alert rule.
3. Observe an approved test condition on a disposable workload or capture a real test incident. Record one signal, fired rule and received notification; if you only tested the action group, say so. Do not interrupt shared monitoring or a real workload for the demo.
4. Save the selected rule, owner and delivery evidence for [episode 11](../11-amba-tuning/README.md). No teardown of shared alerts between episodes.

Sources: [AMBA pattern](https://azure.github.io/azure-monitor-baseline-alerts/patterns/alz/HowTo/deploy/Introduction-to-deploying-the-ALZ-Pattern/), [Microsoft platform monitoring guidance](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/platform/monitoring), [Action groups](https://learn.microsoft.com/en-us/azure/azure-monitor/alerts/action-groups).
