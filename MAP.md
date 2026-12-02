---
bkf_version: "0.3"
description: "Entry map for the Agentic repository: the native macOS notes app, its architecture and verification documents, local build scripts, and repository conventions."
---

# Agentic repository

Agentic is a personal macOS notes app. Its first feature is plain-Markdown notes kept as files in a folder. The product scope is in [README.md](/README.md).

## Task routes

| Task | Start here |
| --- | --- |
| Change how the app is built or organized | [Technical architecture](/docs/technical/architecture.md) |
| Check that a change is verified | [Verification and known gaps](/docs/technical/verification.md) |
| Follow the repository's work-round rules | [Agent instructions](/AGENTS.md) |

## Conventions

Current documentation is routed from [docs/MAP.md](/docs/MAP.md).

Structural rules for code and documents are in [AGENTS.md](/AGENTS.md). How to decide what a document holds is in the [repo library](/repo-library/modules/documentacao.md).

## Member inventory

<!-- BKF:GENERATED-MEMBER-INVENTORY:START -->
| What it is | Document |
| --- | --- |
| Agent rules for this repository: structural rules for code and documents, and the `scripts/restart-app.sh` step that ends a work round changing app use. | [AGENTS.md](/AGENTS.md) |
| Open work that is not scheduled yet, one `###` entry per item, each shown as a To-do card on the board. | [backlog.md](/backlog.md) |
| Current Agentic documentation: technical architecture (one document per concern) and how the code is verified. | [MAP.md](/docs/MAP.md) |
| Procedures specific to the Agentic repository for agents: how to decide what a document holds. | [MAP.md](/repo-library/MAP.md) |
<!-- BKF:GENERATED-MEMBER-INVENTORY:END -->

## Artifact references

- [Package.swift](/Package.swift) defines the products, targets, and the pinned `swift-markdown-engine` revision; the products are the `Agentic` app and the `AgenticCore` library, and the `AgenticFoundationRunner` target runs the Core checks.
- [AgenticInfo.swift](/Sources/AgenticCore/AgenticInfo.swift) is the first UI-independent Core type; Core holds the logic that needs no UI framework.
- [AgenticMain.swift](/Sources/AgenticApp/AgenticMain.swift) is the SwiftUI app entry point.
- [main.swift](/Sources/AgenticFoundationRunner/main.swift) runs the Core checks and prints `PASS` lines.
- [check.sh](/scripts/check.sh) runs every check that works on this machine and stops at the first failure.
- [check-file-size.sh](/scripts/check-file-size.sh) enforces the 500-line limit on Swift files; its shrink-only pins are in `scripts/file-size-baseline.json`.
- [check-function-size.sh](/scripts/check-function-size.sh) enforces the 150-line limit on Swift functions; its shrink-only pins are in `scripts/function-size-baseline.json`.
- [check-style.sh](/scripts/check-style.sh) enforces that views name no font, color or numeric spacing; its shrink-only counts are in `scripts/style-baseline.json`.
- [build-app.sh](/scripts/build-app.sh) builds the local `.app` bundle and signs it with `AGENTIC_CODESIGN_IDENTITY` (default ad-hoc).
- [restart-app.sh](/scripts/restart-app.sh) closes local app instances, builds the debug app, and opens it.
- [Agentic-Info.plist](/Resources/Agentic-Info.plist) supplies the app bundle metadata.
- [AppIcon.svg](/Resources/Icons/AppIcon.svg) is the source of the app icon; `scripts/make-app-icon.sh` renders `Resources/AppIcon.icns` from it.
- [AppIcon-dev.svg](/Resources/Icons/AppIcon-dev.svg) is the same icon with an orange background, for a development build; `scripts/make-app-icon.sh` renders `Resources/AppIcon-dev.icns` from it.
- [MenuBarIcon.svg](/Resources/Icons/MenuBarIcon.svg) is the menu bar glyph. `Resources/Icons/options/` keeps two alternatives (`grid`, `slashes`), each with both SVGs, for a later change of icon.

`.build/`, `.swiftpm/`, and `DerivedData/` hold generated build or package state, not durable context.

`Resources/` holds no secrets, personal data, or build artifacts.
