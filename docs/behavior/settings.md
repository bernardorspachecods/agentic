---
bkf: document
description: "What the Settings window offers: a tabbed window with a Terminal tab (the size of the terminal windows Agentic opens, in columns and rows, where the new iTerm window appears, and the window grid that Arrange tmux Windows uses), a Repositories tab (the menu bar action and the list of repos), a Shortcuts tab (every menu shortcut, changeable by recording a key) a Keep Awake tab (when the Mac is kept awake and the scope), a Models tab (which agents the app uses, in the menu bar usage panel and in starting tasks, and the Codex sign-in) and a Board tab (the reset widths of the board's side columns, and buttons to reset them or to use the widths on the board), when a change applies, the defaults and limits, how to add a tab, and the known gaps about iTerm."
tags: [behavior, settings, tmux, iterm, shortcuts]
---

# Settings

The app's Settings window (Cmd+,) is a tabbed window in the system's style, with a row of icon-and-title tabs. "Terminal" holds the sections "Size" (the size of the tmux session that Agentic creates for a repo, and so of the terminal the owner sees when they open Claude from a repo), "iTerm window" (where the new iTerm window appears) and "Window grid" (the grid that Arrange tmux Windows places the iTerm windows in; its rules are in [Window grid](/docs/behavior/window-grid.md)). "Repositories" holds the menu bar action and the list of repos. "Shortcuts" holds the menu shortcuts, which the owner can change. "Keep Awake" holds the choice of when the Mac is kept awake (never, always, or while a task is working) and the scope of the hold; its behavior is in [Keep Awake](/docs/behavior/keep-awake.md). "Models" holds which agents (Claude, Codex) the app uses, for the menu bar usage panel and for starting tasks, and the Codex sign-in; its rule is in [Usage panel](/docs/behavior/usage.md#choosing-the-providers). "Board" holds the reset widths of the To-do and To be merged columns of the board, with the buttons Reset Column Widths and Use Current Widths.

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Which tabs the Settings window has | [The tabs](#the-tabs) |
| The menu bar action and the list of repositories | [The Repositories tab](#the-repositories-tab) |
| The keyboard shortcuts and how to change one | [The Shortcuts tab](#the-shortcuts-tab) |
| The terminal size and what it is used for | [What the Terminal tab offers](#what-the-terminal-tab-offers) |
| When a change of the terminal size applies | [When the size applies](#when-the-size-applies) |
| Where the new iTerm window appears | [Where the iTerm window appears](#where-the-iterm-window-appears) |
| The grid that Arrange tmux Windows uses | [The Window grid section](#the-window-grid-section) |
| When the Mac is kept awake and its scope | [The Keep Awake tab](#the-keep-awake-tab) |
| Which agents the app uses and the Codex sign-in | [The Models tab](#the-models-tab) |
| The reset widths of the board's side columns | [The Board tab](#the-board-tab) |
| How to add a tab | [Adding a tab](#adding-a-tab) |
| The defaults and limits of the settings | [Default and limits](#default-and-limits) |
| What is not checked for iTerm | [Known gaps: iTerm](#known-gaps-iterm) |

## The tabs

- The window shows its tabs in its toolbar area. The window title is the selected tab's name, and the window's width is fixed while its height follows the selected tab.
- The selected tab is remembered across opens of the window. A missing or unknown stored value selects the first tab.
- **Terminal**, **Repositories**, **Shortcuts**, **Keep Awake**, **Models** and **Board** are the tabs, in that order. Terminal is the first and is selected when nothing is remembered.

## The Repositories tab

Its first section is the picker **Menu bar action**, with three choices in this order: "Open Claude", "Start Task" and "New Note". The choice is the action a repo in the menu bar runs; the other two are buttons under the list. It is saved in the user's defaults under `menuBarAction` as `session`, `start` or `note`, and it defaults to "Start Task" (`start`). A missing or unknown stored value also reads as "Start Task". A change applies to the menu bar panel at once, without a restart. The action's meaning is defined once in the core, `MenuBarAction`.

Its second section manages the list of repos that the menu bar panel shows; the list file and its rules are described in [repos](/docs/behavior/repos.md#the-list). It shows each repo's name and folder, and a repo whose folder is gone is dimmed with "Folder not found".

- **Add Repository…** (at the top, so it stays visible when the list scrolls) adds a folder chosen with the system folder picker. A duplicate, a path that is not a folder or a path that does not exist is refused with an alert in this window.
- The minus button at the end of a row (or "Remove from list" in the row's context menu) removes that repo from the list only, with no confirmation, and never touches its folder.
- With no repos the tab shows an empty state with a hint. A list file that cannot be read is never replaced: the tab shows its path and says it was not changed.
- The tab is a grouped form with a fixed height and scrolls when the list is longer, so the window does not grow with the list.

## The Shortcuts tab

It lists every menu shortcut that the app has, as a grouped form: Notes (New Note, New To-do from Selection), Format (Bold, Heading 1, Heading 2, Heading 3), Card (Open Details, Start, Show Window, Add to To be merged, Take out of To be merged, Delete) and View (Notes, Board, Expand All Repositories, Collapse All Repositories). Each row is named as its menu item is titled, and shows the action and its binding, in the system's order of modifiers and key, such as "⇧⌘T", or "None".

- **Recording**: clicking a binding shows "Type shortcut…". The next key press with its modifiers becomes the binding. Escape cancels and keeps the binding that was there. Delete or Backspace removes the shortcut, which then shows "None". While a row records, its key presses go to the recorder and not to the window or a field.
- **Rules**: a binding must hold Command or Control, so a plain key is never taken from typing in the editor. A binding macOS or the text editing commands keep is refused: Command Q, W, H, M, comma, C, V, X, A, Z and Shift Command Z. A binding another action already uses is refused too. A refused binding shows its reason under its row ("needs Command or Control", "reserved by macOS", or "already used by" the other action) and the row keeps recording, so the owner can type another binding or press Escape. A key with no character to type, such as an arrow key, is refused as unsupported.
- **When it applies**: a change applies to the menus at once, without a restart. Only the changed shortcuts are saved, in the user's defaults. An action with no binding has no shortcut in its menu item.
- **Restore Defaults** removes every change and gives back the defaults.
- **Defaults**: New Note Cmd+N, New To-do from Selection Shift+Cmd+T, Bold Cmd+B, Notes Cmd+1, Board Cmd+2. The three headings, the six Card actions and the two View sidebar actions have none. The Card actions and the sidebar actions are the menu commands of [Board](/docs/behavior/board.md#actions) and [Board](/docs/behavior/board.md#sidebar-and-search). The buttons of the sheets (Return and Escape) and the keys of the board (Return, Space and Delete) are not in this tab, and they stay as they are.
- The tab is a grouped form with a fixed height and scrolls when it is longer than the window, as the Repositories tab does, so it fits a small laptop screen. Restore Defaults and the caption stay reachable at the end of the list.

## What the Terminal tab offers

The tab is a grouped form in the system's style: each group has a title, and its explanation is the group's footer, not a row. The window's height follows the form, so nothing is cut off or scrolls.

- **Columns** and **Rows**: a text field and a stepper for each. Typing is accepted only as a number inside the limits. Submitting a number outside them moves it to the nearest limit.
- **Position**: a menu with "Let iTerm decide" (default), "Center", "Top left", "Top right", "Bottom left", "Bottom right" and "Custom". Custom shows **X** and **Y** fields, in points from the top-left corner of the screen the owner is using. They take the same typing rules as Columns and Rows, and a value is kept between 0 and 20000.
- **Restore Defaults** sets the size, the position and the window grid back to their defaults.
- The values are saved in the user's defaults, so they stay across launches.

## When the size applies

- A new Claude session, opened from the menu bar panel, is created at this size. A change applies to the next launch, without restarting the app.
- A session that already exists is never resized, and neither is any of its windows. Opening Claude in an existing session adds a window and passes no size, so the session keeps its size.

## Where the iTerm window appears

- The position applies only to a **new** iTerm window that Agentic opens for a session, and only when that launch actually opens one. A tab added to a window that is already attached is never moved.
- The screen is the one that contains the mouse pointer at the moment of the click (the main screen when none does). The position is measured on that screen, and a window that would not fit is moved back so it stays inside the screen's visible area (below the menu bar, above the Dock).
- Corner and center positions keep a 24 point margin from the screen's edges. The window keeps the size that the columns and rows set.
- The position is read at every launch, so a change applies to the next launch without a restart.
- Agentic does not move, resize, raise or close any other window, and it never changes a window it did not just see appear.

## The Window grid section

The last section of the Terminal tab, "Window grid", holds the grid fields (Columns, Rows, Horizontal overlap and Vertical overlap, the last two in points) and the switch "Group by repository", each number with a stepper and clamped as the other fields are. They set the grid that the menu bar panel's "Arrange tmux Windows" button places the iTerm windows in, and a change applies at the next click. The rules, the defaults and limits, and the known gaps are in [Window grid](/docs/behavior/window-grid.md); this tab only shows them.

## The Keep Awake tab

A grouped form with two sections, in this order: "Keep the Mac awake", a radio group with "Never" (the default), "Always" and "While a task is working", whose footer explains the third option and, when the system refuses the hold, says "Could not keep the Mac awake."; then "Scope" ("Mac only" or "Mac and display"), whose footer states that closing the lid of a MacBook on battery still sleeps the Mac. The rule, the modes, the scope and the saved values are described in [Keep Awake](/docs/behavior/keep-awake.md); the tab only shows them.

## The Models tab

A grouped form with two sections. "Agents" has one toggle per agent (Claude, Codex); its footer says that an agent turned off is left out of the usage panel and is not offered when starting a task. The last agent on cannot be turned off. "Codex sign-in" is shown only while Codex is on, with the buttons "Sign In to Codex Again…" and "Open CodexBar". The rules are in [Usage panel](/docs/behavior/usage.md#choosing-the-providers); the tab only shows them.

## The Board tab

Two grouped sections. The first holds two number fields, "To-do width" and "To be merged width", in points, each with a stepper, as the Terminal tab's fields have. They hold the reset widths: the widths a side column takes when no width is dragged. Each is clamped to 120 to 600 points when submitted; an empty or invalid entry gives the default, 150. The values are stored under the Settings keys `boardToDoResetWidth` and `boardToMergeResetWidth` and survive relaunches, and an open board shows a change at once.

The second section has the buttons "Reset Column Widths", which removes the two dragged widths so the board shows the reset widths, and "Use Current Widths", which copies the widths the board shows now (the dragged ones, or the reset ones where none is dragged) into the two fields, in whole points. Its footer is one line: "These widths hold until a column is dragged. Reset Column Widths returns to them; Use Current Widths copies the widths on the board into them." The rule for the widths is in [Board](/docs/behavior/board.md#resizing-the-side-columns).

## Adding a tab

For contributors: a tab is one case in the `SettingsTab` enum (`SettingsView.swift`), with its title in `Strings`, its SF Symbol name, and one line in its `view` switch that returns its content view. Nothing else lists the tabs. A tab must hold real settings: no placeholder or empty tabs.

## Default and limits

- Default: 140 columns by 40 rows. Default position: "Let iTerm decide".
- Columns: 20 to 500. Rows: 5 to 200. Custom X and Y: 0 to 20000.
- Window grid: 3 columns and 2 rows by default, with the limits and the other defaults in [Window grid](/docs/behavior/window-grid.md#the-grid-settings).
- The limits and the defaults are defined once in the app's core, `TerminalSize` and `WindowPlacement`. The Settings window and the launch path both use them, so an invalid size or position never reaches tmux or iTerm.
- The shortcut defaults and rules are defined once in the core, `ShortcutAction` and `ShortcutBinding`; the Shortcuts tab and the menus both read them through `ShortcutSettings`.

## Known gaps: iTerm

- The owner's iTerm attaches to tmux in control mode. The window that shows the session is created by iTerm, after the attach. Whether iTerm takes the session's size when it attaches is not known and has not been checked. If iTerm opens its windows at another size, check the profile's size in iTerm Settings.
- Only tmux's side is checked by the runner (the session has the size it was given). The iTerm window size is verified by hand only.
- The window appears at iTerm's own position first and is then moved, and moved again once it has reached its final size, so it may jump briefly (twice).
- Agentic looks for the new window for at most 5 seconds. If iTerm has not shown it by then, nothing is moved and no message is shown.
- A window the owner opens by hand during those seconds, while the position is being applied, could be moved.
