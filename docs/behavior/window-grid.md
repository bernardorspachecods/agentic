---
bkf: document
description: "What Arrange Windows does, and when a new session window arranges the grid: the menu bar panel's button that places the iTerm windows which show a tmux session in a grid (3 columns and 2 rows by default) on the screen under the pointer, the windows it touches, their order, grouping by repository and wrap-around, the Control+digit hotkeys that focus a grid cell's window by its number, the grid settings in the Terminal tab of Settings with their defaults and limits, and the known gaps."
tags: [behavior, tmux, iterm, settings, menu-bar]
---

# Window grid

Arrange Windows is the menu bar panel's button, the last row of the panel. It places the owner's iTerm windows that show a tmux session in one grid on the screen under the pointer: the top row touches the menu bar, the bottom row stops just above the Dock, and neighbors overlap slightly so each one stays visible. The grid is set in the Terminal tab of [Settings](/docs/behavior/settings.md#the-window-grid-section). The panel itself is described in [Repositories](/docs/behavior/repos.md).

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Which iTerm windows are moved and which are left alone | [Which windows it touches](#which-windows-it-touches) |
| The steps and alerts of one Arrange Windows click | [What a click does](#what-a-click-does) |
| The cell sizes and overlaps | [The grid](#the-grid) |
| The cell order, grouping by repository and wrap-around | [Which cell each window takes](#which-cell-each-window-takes) |
| Control+digit focus of a cell's window | [Number hotkeys](#number-hotkeys) |
| Where a window that Agentic opens for a session goes | [New session windows](#new-session-windows) |
| Defaults, limits and stored keys | [The grid settings](#the-grid-settings) |
| What is not handled or checked | [Known gaps](#known-gaps) |

## Which windows it touches

- Only iTerm windows with at least one session whose tmux pane variable (`tmuxWindowPane`) is set, that is, the windows that show a tmux session.
- Minimized windows are left out, so a minimized window takes no cell and leaves no hole in the grid. It stays minimized, and the others keep their cells.
- Every other window is left alone: the iTerm windows with no tmux session and the windows of other apps. None of them is moved, resized, raised or closed.
- tmux is not changed: no session is attached, detached, created or killed.

## What a click does

1. If iTerm is not running, an alert says "iTerm is not running." and nothing else happens.
2. The visible area of the screen under the pointer is read (below the menu bar, above the Dock), the same area the new iTerm window uses.
3. The tmux windows that are not minimized are listed with their current bounds and the folder of their first tmux session. With none, an alert says "No iTerm windows show a tmux session.".
4. The windows are placed in the grid (below), and all the bounds are set in one AppleScript call. If that call fails, an alert says "Couldn't arrange the iTerm windows:" with the reason from iTerm.

The panel closes as soon as the button is chosen, as it does for every row. The arrangement is computed again on each click; nothing is remembered between clicks.

## The grid

- The grid fills the visible area of the screen exactly: the first column starts at the left edge and the last column ends at the right edge; the first row starts against the menu bar and the last row ends just above the Dock.
- Column width is the area width plus the overlaps of the gaps, divided by the number of columns, rounded down. Column *i* starts at the left edge plus *i* times (the width minus the horizontal overlap). The last column ends exactly at the right edge, so it may be up to the number of columns minus one points wider than the others. Rows work the same way vertically.
- Two neighbors overlap by exactly the overlap value.
- Cells are numbered row by row: the top-left cell first, left to right, then the next row.

## Which cell each window takes

Each window is first placed where it is now: its center is matched to the nearest column and the nearest row of the grid, so a center outside the area counts as the nearest edge. Then:

- **Position only** (grouping off): windows are ordered row by row, then left to right, and windows whose centers fall in the same cell are ordered by window id, ascending. Window *k* in that order takes cell *k* modulo the number of cells. Clicking again on an arranged grid changes nothing.
- **Grouped by repository** (on by default): the windows are first split into groups by repository. A window's repository is the longest folder of the repo list that contains its folder, compared folder by folder (so `/Users/x/agent` is not inside `/Users/x/agentic`); a folder under `.claude/worktrees/` counts as its repo root; any other folder is its own group. A window with no tmux folder is a group of its own.
  - Each group takes whole columns when all the groups fit: a group of *n* windows needs as many columns as *n* divided by the rows, rounded up, and the groups sit side by side, with any spare columns left empty. When they do not fit, the groups are laid out one after another, top to bottom and then the next column, so a group can share a column with the next one.
  - Which group goes where is decided by trying every order of the groups (up to seven groups; with more, they keep the order of their current first cell). Each order is scored, and the best is kept: first by how many windows stay in their current column, then by how many stay in their current cell. Ties go to the order whose repo folders sort first.
  - Inside a group, a window that already sits in one of the group's cells keeps that cell; the others fill the group's remaining cells in column order, top to bottom, in the order of their current column, row and window id.
  - So with the owner's layout, a window of one repo in the middle column makes the other windows of that repo join it in the middle column, below it, and the window of another repo in that column moves aside.
- With more windows than cells, the extra windows wrap onto the earliest cells and sit on top of the windows already there.

The rule lives in `WindowGrid` and `WindowGridGrouping` (Core), which also assign the windows; the iTerm scripts are in `ITermWindowScripts` (Core); the button, its alerts and the repo list are in `ITermGridArrange` and `MenuBarPanel` (App).

## Number hotkeys

Control plus a digit, 1 to 9, focuses the iTerm window in that grid cell. They are global: they work while another app is in front. They are registered at launch, only in a build channel that takes the foreground.

- Cells are numbered column by column, from 1: the top-left cell is 1, the bottom-left is 2, the top-middle is 3, the bottom-middle 4, the top-right 5 and the bottom-right 6. The grid is the one in the Terminal tab, so a 2 by 2 grid has numbers 1 to 4.
- The number is computed at each keypress from the windows' current bounds and the screen under the pointer. Nothing is stored at arrange time, so a window that was dragged to another cell answers to the number of the cell it is in now.
- A window's cell is found as Arrange Windows finds it: its center is matched to the nearest column and row, so a window not yet arranged takes the cell nearest its center.
- The hotkeys consider every non-minimized iTerm window, not only the windows that show a tmux session as Arrange Windows does. This is a deliberate trade for speed: one Apple Event lists every window's bounds at once, where finding the tmux windows walked every tab and session and took about half a second. So a keypress is near-instant, and a non-tmux iTerm window in a cell can be the one focused.
- Two windows in one cell: the first one in iTerm's front-to-back order wins.
- Nothing happens, silently (no alert, no beep), when iTerm is not running, no screen is found, the cell is empty, the number is above the cell count, or an AppleScript call fails.
- The window is selected with the same script as the tmux pane focus: it activates iTerm and brings the window forward.
- iTerm has its own "select window" shortcut with numbers in the title bar. Turn it off in iTerm's keyboard settings so it does not conflict with these hotkeys.
- The numbers are not shown on the windows: no title or badge changes.
- There is no Settings toggle and no other modifier.

## New session windows

When Agentic opens a new iTerm window for a session (Open Claude, a board Start), it watches for the window to appear and decides whether to arrange the grid:

- When another tmux window of the same repository is already open, the whole grid is arranged, as a click on Arrange Windows does, so the new window takes a free cell next to its repository's windows (with Group by repository on).
- With **Always arrange new windows** on, the grid is arranged for every new window, whatever its repository.
- Otherwise the window stays where iTerm opened it.

A tab added to a window that is already attached opens no window, so nothing is arranged. The rule is one Core function, `WindowGrid.arrangesNewWindows`; the repository of a window is found as the grouping finds it. Agentic looks for the new tmux window about every 150 ms for at most 5 seconds and arranges the grid as soon as it sees one that qualifies. It arranges once more when no new window has appeared for 1.5 seconds, because iTerm resizes the window to the session's size after the attach. A problem is shown as the launch's message and never undoes the launch. There is no other window position setting.

## The grid settings

The Terminal tab's last section is "Window grid". Each number is a field with a stepper, clamped as the other Terminal fields are.

| Setting | Default | Limits | Stored as |
| --- | --- | --- | --- |
| Columns | 3 | 1 to 6 | `gridColumns` |
| Rows | 2 | 1 to 4 | `gridRows` |
| Horizontal overlap (points) | 20 | 0 to 200 | `gridHorizontalOverlap` |
| Vertical overlap (points) | 20 | 0 to 200 | `gridVerticalOverlap` |
| Group by repository | on | on or off | `gridGroupByRepo` |
| Always arrange new windows | off | on or off | `gridAlwaysForNewWindows` |

- A typed number outside the limits moves to the nearest limit when submitted. A stored value outside the limits is clamped when it is read, and a missing value gives the default.
- The values are read at every click, so a change applies at once, without a restart. They survive relaunches, and Restore Defaults in the Terminal tab sets all of them back.

## Known gaps

- Only the geometry, the grouping rule and the script text are checked by the runner. The AppleScript run, the look on screen, and the arrangement on a second display are verified by hand only; a screen with a negative origin has not been checked.
- A window's repo comes from the folder of its first tmux session only. A shell that has `cd`'d elsewhere is grouped by where it is now, and a window whose first session has no folder is its own group.
- The repo list decides the groups: a repo that is not in the list is grouped by its folder (or its worktree's repo root), not by its name.
- With more windows than cells, the layout is stable only up to the wrap-around: the windows that share a cell are ordered by id, so a second click can move a window that wrapped onto a cell.
- When the groups do not fit, a group can share a column with the next one, and a group can be split across cells that do not touch.
- A window whose minimum size is larger than its cell may not shrink to it, so it can be larger than its cell and cover its neighbors.
- A full-screen iTerm window is not handled: iTerm may ignore the bounds or keep the window full-screen.
- The bounds are set in one script, which stops at the first window iTerm refuses (for example, one closed while the script runs). The windows set before it stay moved, and no message names the window that failed beyond the reason iTerm gives.
- The number hotkeys read the windows and the screen at each keypress and run on the main thread, as Arrange Windows does; the AppleScript calls are not timed out separately.
- The number hotkeys count every non-minimized iTerm window, tmux or not, so a plain iTerm window can take a cell and be focused by its number. Arrange Windows still places only the tmux windows.
- The arrangement covers the windows open at the click only; a tmux window opened by hand afterwards is not placed until the button is chosen again (see [New session windows](#new-session-windows) for the ones Agentic opens). A minimized window is not placed either, and is not restored.
