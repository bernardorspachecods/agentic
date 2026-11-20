---
description: "Current Agentic documentation: technical architecture (one document per concern) and how the code is verified."
---

# Agentic documentation

## Task routes

| Task | Start here |
| --- | --- |
| Change module boundaries or coordination | [Technical architecture](/docs/technical/architecture.md) |
| Check what is verified and what is not | [Verification and known gaps](/docs/technical/verification.md) |
| Check what the notes window does and what is not done yet | [Notes window](/docs/behavior/notes.md) |
| Check how repositories are managed and how Open Claude opens a session | [Repositories](/docs/behavior/repos.md) |
| Check what the board section shows, its actions and what it never touches | [Board window](/docs/behavior/board.md) |
| Check what the usage footer shows, its states and refresh rules | [Usage footer](/docs/behavior/usage.md) |
| Check what the Settings window offers and when a size applies | [Settings](/docs/behavior/settings.md) |

## Conventions

Before writing or revising a document here, follow [documentacao.md](/repo-library/modules/documentacao.md) in the repo library.

## Member inventory

<!-- BKF:GENERATED-MEMBER-INVENTORY:START -->
| What it is | Document |
| --- | --- |
| What the board section does: its columns and where each card comes from (stored tasks and repo backlogs), adding, deleting, marking done and showing a task's window, what is never touched, the one-second reload, and the known gaps. | [board.md](/docs/behavior/board.md) |
| What the notes window does: which files are notes (the notes files in each repository's root), the sidebar by repository, creating, deleting and editing notes, when text is saved, and the known gaps. | [notes.md](/docs/behavior/notes.md) |
| What repositories do: the list kept in Settings, the Open Claude action from the menu bar panel (tmux session, new window or tab in iTerm, Automation permission), with the known gaps. | [repos.md](/docs/behavior/repos.md) |
| What the Settings window offers: a tabbed window with a Terminal tab (the size of the terminal windows Agentic opens, in columns and rows, and where the new iTerm window appears), a Repositories tab (the list of repos) and a Shortcuts tab (every menu shortcut, changeable by recording a key), when a change applies, the defaults and limits, how to add a tab, and the known gaps about iTerm. | [settings.md](/docs/behavior/settings.md) |
| What the menu bar usage panel shows: the Claude and Codex session and weekly usage from the CodexBar command line, the expandable rows with their reset time, the attention icon, each failure state, the refresh rules, and the known gaps. | [usage.md](/docs/behavior/usage.md) |
| Technical architecture of the Swift code: the boundary between the Core and App targets, who coordinates state, and where notes live. | [architecture.md](/docs/technical/architecture.md) |
| How the Agentic code is verified: the one command that runs every check on this machine, what each check covers, and the areas with no automated coverage that must be treated as known gaps. | [verification.md](/docs/technical/verification.md) |
<!-- BKF:GENERATED-MEMBER-INVENTORY:END -->
