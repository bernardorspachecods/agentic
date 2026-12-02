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
| Check what the board section shows, its actions and what it never touches | [Board section](/docs/behavior/board.md) |
| Check what the usage footer shows, its states and refresh rules | [Usage footer](/docs/behavior/usage.md) |
| Check what the Settings window offers and when a size applies | [Settings](/docs/behavior/settings.md) |
| Check what Arrange Windows does, which iTerm windows it moves, and the grid settings | [Window grid](/docs/behavior/window-grid.md) |
| Check how a spoken or typed voice note is filed into a repository's notes, which shortcut and model it uses, and what is not built | [Voice notes](/docs/behavior/voice-notes.md) |
| Check how the Mac is kept awake (never, always, or while a task is working) and its scope | [Keep Awake](/docs/behavior/keep-awake.md) |
| Check the Daily document: the daily.md file at the root of the agentic repository, its saving and outside changes | [Daily](/docs/behavior/daily.md) |

## Conventions

Before writing or revising a document here, follow [documentacao.md](/repo-library/modules/documentacao.md) in the repo library.

## Member inventory

<!-- BKF:GENERATED-MEMBER-INVENTORY:START -->
| What it is | Document |
| --- | --- |
| The Board section's three columns (To-do, Working, To be merged), the cards that need a live agent window, the merge queue and its standing, folded unit summaries, repository filters and counts, task actions and gestures, refresh rules, and known gaps. | [board.md](/docs/behavior/board.md) |
| The Daily document in the Notes sidebar: one daily.md at the root of the agentic repository, the repository rule, the sidebar row and its selection, the empty and unreadable states, saving, outside changes and the conflict banner, images, the memory, and the known gaps. | [daily.md](/docs/behavior/daily.md) |
| What Keep Awake does: one setting in the Keep Awake tab of Settings with three modes (never, always, while a task is working), Never by default; the rule of each mode, the 10-second check of the Board in the working mode, the always mode being remembered across launches, the scope of the hold (Mac only or Mac and display), the lid-closed limit, the blue middle line of the menu bar and toolbar glyph while the Mac is held, and the known gaps. | [keep-awake.md](/docs/behavior/keep-awake.md) |
| What the notes window does: which files are notes (the notes files in each repository's root), the sidebar by repository, creating, deleting and editing notes, when text is saved, and the known gaps. | [notes.md](/docs/behavior/notes.md) |
| What repositories do: the list kept in Settings, the menu bar panel's repo rows, with Open Claude's session (tmux session, new window or tab in iTerm, Automation permission), with the known gaps. | [repos.md](/docs/behavior/repos.md) |
| What the Settings window offers: a tabbed window with a Terminal tab (the size of the terminal windows Agentic opens, in columns and rows, where the new iTerm window appears, and the window grid that Arrange Windows uses), a Repositories tab (the menu bar action and the list of repos), a Shortcuts tab (every menu shortcut, changeable by recording a key) a Keep Awake tab (when the Mac is kept awake and the scope), a Models tab (which agents the app uses, in the menu bar usage panel and in starting tasks, and the Codex sign-in) and a Board tab (the reset widths of the board's side columns, and buttons to reset them or to use the widths on the board), when a change applies, the defaults and limits, how to add a tab, and the known gaps about iTerm. | [settings.md](/docs/behavior/settings.md) |
| What the menu bar usage panel shows: the Claude and Codex session and weekly usage from the CodexBar command line, which providers are shown and the Codex sign-in from Settings, the expandable rows with their reset time, each failure state, the refresh rules, and the known gaps. | [usage.md](/docs/behavior/usage.md) |
| What voice notes do: the spoken and typed capture from one global shortcut, the preview, the owner's corrections, the save into a repository's notes file or the Daily file, how the local model is chosen and what it is told, what happens with no model, permissions, and the known gaps. | [voice-notes.md](/docs/behavior/voice-notes.md) |
| What Arrange Windows does: the menu bar panel's button that places the iTerm windows which show a tmux session in a grid (3 columns and 2 rows by default) on the screen under the pointer, the windows it touches, their order, grouping by repository and wrap-around, the Control+digit hotkeys that focus a grid cell's window by its number, the grid settings in the Terminal tab of Settings with their defaults and limits, and the known gaps. | [window-grid.md](/docs/behavior/window-grid.md) |
| Technical architecture of the Swift code: the boundary between the Core and App targets, who coordinates state, and where notes live. | [architecture.md](/docs/technical/architecture.md) |
| How the Agentic code is verified: the one command that runs every check on this machine, what each check covers, and the areas with no automated coverage that must be treated as known gaps. | [verification.md](/docs/technical/verification.md) |
<!-- BKF:GENERATED-MEMBER-INVENTORY:END -->
