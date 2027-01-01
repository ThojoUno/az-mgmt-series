# Tune AMBA alerts people can act on

**Status:** draft; verify on the pinned AMBA release. Sources in the [guide](README.md), checked December 31, 2026.

## Hook — noisy doesn't mean unimportant

> **Screen:** existing baseline alert and its routing. Use recorded lab evidence, not an invented result.

“This alert is telling me something true but not useful at this threshold. I don't want a second copy with a different threshold, and I don't want to mute the whole subscription.”

## Change the owner, not the copy

Show the AMBA assignment and original threshold, then the approved configuration diff. Point to the exact scope and filters on any existing processing rule you adjust. Explain one difference: did we change when an alert fires, or what happens after it fires?

## Prove the target and a control

Show the chosen lab case and receiver, then check the unrelated control. Use observed behavior; identify what is unproven if no live condition was produced. Leave one documented rollback path. Wrap: “Next, verify these controls when a workload is new, not just after you've tuned an old one.”
