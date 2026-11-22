---
bkf: document
description: "Agent rules for this repository: structural rules for code and documents, and the `scripts/restart-app.sh` step that ends a work round changing app use."
tags: [agents, workflow]
---

# Repository-specific instructions

- Limit Swift files to 500 lines and functions to 150. Split by cohesion and define shared logic once.
- Use roles and constants from `Sources/AgenticApp/DesignSystem*.swift` for fonts, colors, opacity, and spacing in views.
- Reduce size and style baselines only. Run `scripts/check.sh` after code changes. See [verification](/docs/technical/verification.md) for coverage and gaps.
- Add an `AgenticFoundationRunner` check for every behavior change in Core or coordination logic testable without real windows. View changes are exempt.
- Keep rules, reasons, boundaries, and known gaps in one owner document per topic. Link from other documents and update the owner with the behavior. See [documentation](/repo-library/modules/documentacao.md).
- Use American English in UI text, Core messages, documentation, comments, and identifiers.

## Finishing app changes

At the end of a round that affects app use, run `./scripts/restart-app.sh`. Confirm it built and opened the app before handing off. Report failures and leave other agents' work alone. Commits and documentation-only changes do not require a restart.
