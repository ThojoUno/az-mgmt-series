# Azure Monitor Baseline Alerts on an existing landing zone

**Status:** draft; film only after verifying a named release and the real delivery path. Sources linked in the [guide](README.md), checked December 31, 2026.

## Hook — one signal, two notifications

> **Screen:** ALZ hierarchy, then the inventory worksheet (redact IDs). Use a diagram if there is no observed duplicate.

“The landing zone is already collecting data. Today we decide what should wake someone up. First, find out who owns each alert. If an existing rule does the job, another one doesn't improve coverage.”

## Inventory first

Show existing Service Health or other baseline coverage. Pick one rule and show its scope, condition, owner and receiver. Give the decision branches: reuse AMBA already present, keep a rule already owned by ALZ, or add a missing rule using AMBA. No new workspace or VM for this demo.

## Approved change or reuse

For a missing rule, show the release-specific upstream parameters, selected coverage and redacted preview. Explain who approves and who receives notifications. Show existing-resource remediation only if the selected policy requires it. If AMBA is already deployed, show its assignments and skip the apply footage.

## Prove the path

Show the relevant signal, the fired rule and the received notification. If you only tested an action group, label it “delivery test only.” Leave the selected rule in place for episode 11. Wrap: “Next, we'll tune one rule without suppressing a different signal.”
