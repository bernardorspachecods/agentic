---
bkf: document
description: "Agent rules for this repository: structural rules for code, and the `bkf open install` step that follows merging a change to app use."
tags: [agents, workflow]
---

# Repository-specific instructions

- Limit Swift files to 500 lines and functions to 150. Split by cohesion and define shared logic once.
- Use roles and constants from `Sources/AgenticApp/DesignSystem*.swift` for fonts, colors, opacity, and spacing in views.
- Reduce size and style baselines only. Run `bkf check` after code changes (`bkf check --fast` in the middle). See [technical](/docs/technical.md) for how to verify and the accepted gaps.
- Add an `AgenticFoundationRunner` check for every behavior change in Core or coordination logic testable without real windows. View changes are exempt.
- Use American English in UI text, Core messages, documentation, and identifiers.

## Finishing app changes

After merging a change that affects app use, run `bkf open install` from the main checkout, never from an unmerged branch. Confirm it built, installed and opened the app before handing off. Report failures and leave other agents' work alone. Commits and documentation-only changes do not require a restart.
