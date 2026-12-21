---
bkf: document
description: "What Agentic is for and the intent, boundaries, decided rules, refusals and open gaps of its notes, board, sessions, usage, Keep Awake, Lid Closed, settings and window grid."
tags: [product, intent, notes, board, sessions, usage]
---

# Product

Agentic is a small Mac app for one owner. It keeps notes and a backlog in their repositories, starts agent sessions for them in tmux and iTerm, and shows how much agent usage is left. The files it works on are the source of truth. The app keeps only its own settings and the repository list.

## Navigation map

| Looking for | Section |
| --- | --- |
| What the app leaves to other tools and never does | [Boundaries](#boundaries) |
| Repositories | [Repositories](#repositories) |
| Notes | [Notes](#notes) |
| Daily | [Daily](#daily) |
| Side panel | [Side panel](#side-panel) |
| To-do list and backlog entries | [Board](#board) |
| Starting sessions and the New form | [Starting sessions](#starting-sessions) |
| Usage | [Usage](#usage) |
| Settings | [Settings](#settings) |
| Keep Awake | [Keep Awake](#keep-awake) |
| Lid Closed | [Lid Closed](#lid-closed) |
| Arranging and swapping iTerm windows | [Window grid](#window-grid) |

## Boundaries

- Worktrees, branches, the merge queue and agent launches belong to `bkf`. The app asks `bkf` to start work and does not do it itself.
- Usage numbers belong to CodexBar. The app reads them and asks no provider directly. It never reads CodexBar's credentials, cookies or keychain.
- The app never closes, kills, detaches or deletes a tmux session or an iTerm window. It moves iTerm windows only to arrange the grid or to swap two of them when the owner drags one onto the other, see [Window grid](#window-grid).
- The app does not commit or change `.gitignore`.

## Repositories

- The repository list is kept outside the repositories, never with the notes.
- Removing a repository from the list never touches its folder or its files.
- A list file that cannot be read is never replaced. The owner repairs it by hand.
- Repositories sort by name everywhere, so no view disagrees with another.

## Notes

- A note is a file in a repository's root named `notes`, `notes2`, `notes3`, and so on. Any other Markdown file, a subfolder or a link out of the repository is not a note.
- A new note takes the first free name, so it never overwrites a file. The app never deletes a note on its own. Deleting asks first and moves the note to the Trash.
- Edits are saved without asking, shortly after typing and before the selection changes.
- Outside changes are followed by comparing text. If the owner has unsaved text when a change arrives, nothing is overwritten: the owner picks one version, and the other is kept as a new note.
- Pasted images go to `.notes-assets/` in the repository and are never removed automatically.
- Gaps:
  - Notes carry no privacy marker, and nothing stops an agent from reading them. A committed note is visible to anyone with the repository.
  - Outside changes arrive about a second late; two changes within that second show only the last.
  - There is no merge and no undo of a removed selection.
  - If a repository is removed while its open note has unsaved text, the note cannot be left until the text is put back or the folder returns. Quitting then drops the text without asking.
  - An image copied in Finder that fails to save may still paste its file name as text.

## Daily

- Daily is one file, `daily.md`, at the root of the repository named `agentic` (any case). It is ignored by git.
- Daily never edits another file, and nothing is written until the owner types.
- A `daily.md` that is not UTF-8 text is shown as unreadable and is never overwritten.
- Gap: "Use the disk version" discards the editor's unsaved text, because Daily has no second place to keep it.

## Side panel

- A thin tab sits on the right edge of the primary screen, centered vertically. Pointing at it opens a panel of the full visible height, over any app and any Space, without taking keyboard focus. Clicking in the panel gives it focus.
- Unpinned, the panel closes as soon as the pointer leaves it, even while typing, unless a menu or sheet is open. Opened by the hotkey with the pointer elsewhere, it stays until the pointer has entered and left, or it loses keyboard focus. Escape closes it unless it is pinned. A global shortcut, Control-Option-N unless changed in Settings, Shortcuts, toggles it, pinned or not, and gives it focus when it opens.
- The sidebar runs the full height of the panel; the header above the editor holds the app logo, a New Note button and the pin. A list in the panel selects daily.md (the same text as the main window's Daily), the Markdown or plain-text files the owner adds in Settings, Side Panel, and the notes of each repository; the selected file is shown and edited beside the list. New Note opens the same add form as the main window's plus, with Note chosen and the repository of the selected file preselected, or agentic when the file is outside every repository. Removing a file from the list never touches it.
- A file that no longer exists shows "File not found" and is never created again. Image paste works only for a file at the root of an added repository.
- Settings turns the panel off, which also unregisters its global shortcut. It is on by default.
- Right-clicking selected text offers New To-do and Start Task, as in the main window.
- Gap: the panel has no resizing and no other screen edge.

## Board

- The board is one To-do list: the `###` entries of `backlog.md` or `plans/backlog.md` in each repository, in file order.
- The board is read-only except for two actions. New To-do appends an entry to `backlog.md`. The detail view edits one entry.
- The app never deletes or reorders entries. An edit is refused if the entry changed or disappeared since it was opened, and text outside that entry is kept byte-identical. Writes are atomic and go only to regular files, never symlinks.
- Add refuses an entry that would not read back as written, such as a description with its own heading.
- Gaps: starting an entry does not mark it, so it can be started twice. Entries cannot be reordered or deleted in the app.

## Starting sessions

- The New and Start form is one floating window, wherever it is opened from. It opens centered and stays where the owner drags it, by its top strip, on the first click even without focus. It stays above the main window while the app is in front. Text sent to an open form is added after what it already holds.
- Starting a task runs through `bkf`. Its prompt carries the entry's text and any extra text the owner adds. The prompt names no implementer.
- The form closes as soon as the session exists. Attaching and placing the iTerm window come afterwards. A problem there shows in an alert, because the session is already running and a retry would open another one.
- A launch that fails before the session exists keeps the form open with everything typed and the error shown inside it.
- Launches run one after another, so a second request cannot open a duplicate window while one is still opening.
- A task started from a note selection may remove that selected text from the note, only after a successful launch and only while the removal option is on. The text is not removed when it occurs more than once, and the file is never deleted.
- Open Claude opens a repository's session with no prompt. If iTerm already shows that session, the new window joins it as a tab.
- Gaps: this depends on `bkf`, tmux and claude being on the login PATH. The tab join needs an iTerm setting the app does not set. A session shown only by another tmux client is not found.

## Usage

- The panel shows Claude and Codex usage as CodexBar reports it. Antigravity can be shown too, but the app does not start tasks with it.
- A warning color appears when a window would run out before its reset at the current rate. It is off below 5% spent, because early readings are noise. CodexBar reports a pace only for some providers, so the app applies this one rule to all of them.
- Reads run on a timer whether or not the app is active, because the app is mostly a menu bar item and would otherwise go stale. After a failure, retries back off. Reads never overlap.
- CodexBar's error text is never shown, because it may contain account details.
- Sign-in happens in CodexBar, for every provider. The app only opens it and has no sign-in flow of its own.
- Gaps: the output format was verified against one CodexBar version only; a different one makes the read fail rather than guess. The numbers can be minutes old. A failing provider does not say why.

## Settings

- Shortcuts must hold Command or Control. macOS and text-editing keys are refused, and a shortcut already in use is refused. A plain key is never taken from typing.
- A new terminal size never resizes an existing session.
- The opening text for tasks fills only an empty Task description in the add form, and does not name the task unless nothing else is written.

## Keep Awake

- Modes are Never (the default), Always, and While Claude is working. Always is remembered across launches and holds the Mac even when no agent runs; nothing reminds the owner that it is on.
- The working mode counts Claude sessions that are busy, including background commands they left running. The app reads Claude's own status because `bkf` keeps no working state.
- Keep Awake does not cover a closed lid: on battery, closing the lid still sleeps the Mac unless Lid Closed is on.
- If the system refuses the hold, Settings says so.
- Gaps: Codex and Antigravity sessions never count. A background command that never ends, such as a dev server, keeps the Mac awake with no time limit.

## Lid Closed

- Lid Closed is independent of Keep Awake. Its switch is only in Settings, under Keep Awake; the menu bar panel has no control.
- While the switch is on, the Mac keeps working with the lid closed and with no monitor or charger, until the owner turns it off.
- Turning the switch on asks for the owner's password once.
- Options: Work on battery, on by default; Stop at battery level, Never, 5%, 10%, 20% by default, or 30%, which never applies on the charger; Stay awake, Until I turn it off by default, or Only while Claude is working, which lets the Mac sleep after 60 seconds with no busy Claude session. Codex and Antigravity sessions do not count.
- A pause leaves the switch on: on battery with Work on battery off, a battery at or below the limit, or, while working, no busy Claude session. The Mac sleeps normally until the pause ends.
- The switch and its options are remembered across launches.
- Gaps: a closed Mac in a bag or a hot car can overheat. After a kill or a crash, sleep stays disabled until the app opens again. Quitting or restarting the app restores sleep. While the switch is active, the Mac does not sleep, not even from the Apple menu.

## Window grid

- Arrange Windows places the iTerm windows that show tmux sessions, on screen in the current Space, in a grid on the screen under the pointer. Minimized windows and windows of other Spaces are left out. Other windows are not touched.
- Moving windows needs the Accessibility permission for Agentic. The app asks once per run; without it, the windows move through AppleScript, as before.
- Windows of one repository are kept together by default.
- Rearranging after a window is closed and after one is moved are separate options, both off by default. They follow the same order rules as Arrange Windows, with no swapping, and use the screen that holds most of the windows, so a window dragged to another screen comes back.
- Swap windows by dragging is on by default. While an iTerm window is dragged, the grid cell under the pointer is highlighted; releasing the window swaps it with the window in that cell, which goes to the dragged window's old place. With Group by repository on, when each column holds windows of one repository only, dropping onto another repository's window trades the two repositories' whole columns instead. In a repository swap, floating windows stay where they are. Off, the drag does nothing.
- Windows that exceed the grid's cells keep the cell size and float above it, centered where columns meet, in layers spaced evenly down the screen, so no window fully hides another. Control with a digit never reaches them.
- A new session window is arranged automatically only when another window of the same repository is open, or when the owner has chosen to arrange every new window.
- Control with a digit focuses the window in that cell. These keys are global and count every iTerm window, tmux or not.
- Gaps: the screen look, a drag, a second display and the Accessibility move are checked by hand only. Full-screen windows are not handled. A move that fails partway leaves earlier windows moved.
