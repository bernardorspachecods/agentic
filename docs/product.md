---
bkf: document
description: "What Agentic is for and the intent, boundaries, decided rules, refusals and open gaps of its surfaces, notes, sessions, usage, Keep Awake, Lid Closed, devlab's lights, settings, text selection and window grid."
tags: [product, intent, notes, sessions, usage]
---

# Product

Agentic is a small Mac app for one owner. It keeps notes in their repositories, starts agent sessions for them in tmux and iTerm, and shows how much agent usage is left. The files it works on are the source of truth. The app keeps only its own settings and the repository list.

It has no main window and no Dock icon, on purpose: the owner uses only the side panel and the menu bar button. Settings and Quit have no rows there, by the owner's choice: Command-Comma and Command-Q do both. Opening the running app again opens the side panel, or Settings when the side panel is off.

## Navigation map

| Looking for | Section |
| --- | --- |
| What the app leaves to other tools and never does | [Boundaries](#boundaries) |
| Repositories | [Repositories](#repositories) |
| Notes | [Notes](#notes) |
| Daily | [Daily](#daily) |
| Side panel | [Side panel](#side-panel) |
| Copy on select | [Text selection](#text-selection) |
| Starting sessions and the New form | [Starting sessions](#starting-sessions) |
| Usage | [Usage](#usage) |
| Settings | [Settings](#settings) |
| Keep Awake | [Keep Awake](#keep-awake) |
| Lid Closed | [Lid Closed](#lid-closed) |
| The switch for devlab's lights | [Devlab](#devlab) |
| Arranging and swapping iTerm windows | [Window grid](#window-grid) |

## Boundaries

- Worktrees, branches, the merge queue and agent launches belong to `bkf`. The app asks `bkf` to start work and does not do it itself.
- Usage numbers belong to CodexBar. The app reads them and asks no provider directly. It never reads CodexBar's credentials, cookies or keychain.
- The app never types into, resizes, closes, kills, detaches or deletes a tmux session, and never closes an iTerm window. It moves iTerm windows only to arrange the grid or to swap two of them when the owner drags one onto the other, see [Window grid](#window-grid).
- The app does not commit or change `.gitignore`.
- Backlogs belong to their repositories. The app has no board or to-do list and never reads or writes `backlog.md`.

## Repositories

- The repository list is kept outside the repositories, never with the notes.
- Removing a repository from the list never touches its folder or its files.
- A list file that cannot be read is never replaced. The owner repairs it by hand.
- Repositories sort by name everywhere, so no view disagrees with another.

## Notes

- A note is a file in a repository's root named `notes`, `notes2`, `notes3`, and so on. Any other Markdown file, a subfolder or a link out of the repository is not a note.
- A new note takes the first free name, so it never overwrites a file. The app never deletes a note on its own. Deleting asks first and moves the note to the Trash.
- Edits are saved without asking, shortly after typing and before the selection changes. While saving a file that still exists fails, the selection stays on it.
- Outside changes are followed by comparing text. If the owner has unsaved text when a change arrives, nothing is overwritten: the owner picks one version, and the other, unless blank, is kept as a new note. Unsaved text of a note that disappears from disk is kept as a new note too.
- Quitting saves or copies unsaved text, and asks before dropping any that it could not.
- Pasted images go to `.notes-assets/` in the repository and are never removed automatically.
- Gaps:
  - Notes carry no privacy marker, and nothing stops an agent from reading them. A committed note is visible to anyone with the repository.
  - Outside changes arrive about a second late; two changes within that second show only the last.
  - There is no merge and no undo of a removed selection.
  - An image copied in Finder that fails to save may still paste its file name as text.

## Daily

- Daily is one file, `daily.md`, at the root of the repository named `agentic` (any case). It is ignored by git.
- Daily never edits another file, and nothing is written until the owner types.
- A `daily.md` that is not UTF-8 text is shown as unreadable and is never overwritten.
- Gap: "Use the disk version" discards the editor's unsaved text, because Daily has no second place to keep it.

## Side panel

- A thin tab sits on the right edge of the primary screen, centered vertically. Pointing at it opens a panel of the full visible height, over any app and any Space, without taking keyboard focus. Clicking in the panel gives it focus.
- Unpinned, the panel closes as soon as the pointer leaves it, even while typing, unless a menu or sheet is open. Opened by the hotkey with the pointer elsewhere, it stays until the pointer has entered and left, or it loses keyboard focus. Escape closes it unless it is pinned. A global shortcut, Control-Option-N unless changed in Settings, Shortcuts, toggles it and gives it focus when it opens.
- Pinned, the panel is an ordinary window, by the owner's choice: others can cover it, and it is brought forward from Mission Control. So the pointer never gives it focus, the tab is gone while it is open, and the shortcut brings it forward when it lacks focus instead of closing it.
- Hiding the sidebar narrows the panel and leaves the text its width, by the owner's choice. The toggle moves away from the pointer, so an unpinned panel then stays until the pointer comes back and leaves.
- The header logo is the menu bar glyph in one color, without its state colors, so it does not repeat the menu bar.
- The panel lists and edits daily.md, the Markdown or plain-text files the owner adds in Settings, Side Panel, and the notes of each repository. New Note opens the New form, with Note chosen and the repository of the selected file preselected, or agentic when the file is outside every repository. Removing a file from the list never touches it.
- An added file that no longer exists stays listed, shows "File not found" and is never created again. Image paste works only for a file at the root of an added repository.
- Settings turns the panel off, which also unregisters its global shortcut. It is on by default.
- Right-clicking selected text offers Open Claude.
- Arrow keys in the sidebar keep the keyboard there; Return or clicking a note moves it to the text.
- Gap: the panel has no resizing and no other screen edge.

## Text selection

- Selecting text with the mouse copies it, everywhere in the app, because the owner wants it to work as in the terminal and in Viewer. Selecting with the keyboard does not, and there is no setting.
- Notes are editable, so pasting over the text just selected pastes what the clipboard held before: otherwise selecting a word to replace it would destroy what was about to be pasted. A clipboard manager still records both.

## Starting sessions

- The New and Start form is one floating window, wherever it is opened from. It opens centered and stays where the owner drags it, by its top strip, on the first click even without focus. It stays above other windows while the app is in front. Text sent to an open form is added after what it already holds.
- There is one way to start a session, by the owner's choice: a session with no description and a task are the same form and the same launch through `bkf`, never two flows.
- The description is optional. The mode belongs to it: without a description no prompt is sent and the mode does not apply. An untouched opening text is not a description.
- The session works in its own prepared worktree. A folder outside git can have no worktree, so there it works in the folder itself.
- The form closes as soon as the session exists. Attaching and placing the iTerm window come afterwards. A problem there shows in an alert, because the session is already running and a retry would open another one.
- A launch that fails before the session exists keeps the form open with everything typed and the error shown inside it.
- Launches run one after another, so a second request cannot open a duplicate window while one is still opening.
- A session started from a note selection may remove that selected text from the note, only after a successful launch and only while the removal option is on. The text is not removed when it occurs more than once, and the file is never deleted.
- Open Claude on a selection opens the form on the repository that the headings above the selection name, the deepest first, because the owner files tasks under a repository's name. A heading names a repository by its full name, or by its first word when only one repository starts with it; without a match the choice of repository is unaffected.
- If iTerm already shows the repository's session, the new window joins it as a tab.
- Gaps: this depends on `bkf`, tmux and claude being on the login PATH. The tab join needs an iTerm setting the app does not set. A session shown only by another tmux client is not found.

## Usage

- The panel shows Claude and Codex usage as CodexBar reports it. Antigravity can be shown too, but the app does not start sessions with it.
- A warning color appears when a window would run out before its reset at the current rate. It is off below 5% spent, because early readings are noise. CodexBar reports a pace only for some providers, so the app applies this one rule to all of them.
- Reads run on a timer whether or not the app is active, because the app is a menu bar item and would otherwise go stale. After a failure, retries back off. Reads never overlap.
- CodexBar's error text is never shown, because it may contain account details.
- Sign-in happens in CodexBar, for every provider. The app only opens it and has no sign-in flow of its own.
- Gaps: the output format was verified against one CodexBar version only; a different one makes the read fail rather than guess. The numbers can be minutes old. A failing provider does not say why.

## Settings

- Shortcuts must hold Command or Control. macOS and text-editing keys are refused, and a shortcut already in use is refused. A plain key is never taken from typing.
- The opening text goes at the top of the Claude description in the New form, above selected or typed text, once. A note never gets it. It does not name the session.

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

## Devlab

- The menu bar panel, above the start rows, and Settings have a switch for the lights of devlab, the owner's Linux PC, because the owner asked to turn them off from the Mac.
- Reaching devlab belongs to the `homelab` command. The app asks it and never connects to devlab itself.
- The switch shows the last setting asked for, from here or elsewhere, because the light controller cannot be read.

## Window grid

- Arrange Windows is a row of the menu bar panel that is off by default and turned on in Settings, under Terminal: the owner relies on the automatic arranging and wants the row back only if that is turned off. It places the iTerm windows that show tmux sessions, on screen in the current Space, in a grid on the screen under the pointer. Minimized windows and windows of other Spaces are left out. Other windows are not touched.
- Mission Control, App Exposé and Show Desktop never move or reorder windows.
- The app asks for the Accessibility permission once per run. Without it, Arrange Windows and new session windows still work, through AppleScript, but rearranging after a close or a move and swapping by dragging do nothing.
- The grid fills down each column, from the left: top left, bottom left, then the top and bottom of the next column. Control with a digit counts in the same order. The repository of a window does not change its place: keeping repositories together, in columns of their own, was tried and removed by the owner's choice, because it moved open windows and was more complex.
- A new session window takes the next free place, and the windows already open keep their order.
- Rearranging after a window is closed and after one is moved are separate options, both off by default. They follow the same order rules as Arrange Windows, with no swapping, and use the screen that holds most of the windows, so a window dragged to another screen comes back.
- Swap windows by dragging is on by default. While an iTerm window is dragged, the grid cell under the pointer is highlighted; releasing the window swaps it with the window in that cell, which goes to the dragged window's old place. Off, the drag does nothing.
- Windows that exceed the grid's cells keep the cell size and float above it, centered where columns meet, in layers spaced evenly down the screen, so no window fully hides another. Control with a digit never reaches them.
- A new session window is arranged automatically only when another window of the same repository is open, or when the owner has chosen to arrange every new window.
- Control with a digit focuses the window in that cell. These keys are global and count every iTerm window, tmux or not.
- Gaps: the screen look, a drag, a second display and the Accessibility move are checked by hand only. Full-screen windows are not handled. A move that fails partway leaves earlier windows moved.
