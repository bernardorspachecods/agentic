---
bkf: document
description: "What Arrange tmux Windows does: the menu bar panel's button that places the iTerm windows which show a tmux session in a grid (3 columns and 2 rows by default) on the screen under the pointer, the windows it touches, their order, grouping by repository and wrap-around, the grid settings in the Terminal tab of Settings with their defaults and limits, and the known gaps."
tags: [behavior, tmux, iterm, settings, menu-bar]
---

# Window grid

Arrange tmux Windows is the menu bar panel's button (under Open Notes). It places the owner's iTerm windows that show a tmux session in one grid on the screen under the pointer: the top row touches the menu bar, the bottom row stops just above the Dock, and neighbors overlap slightly so each one stays visible. The grid is set in the Terminal tab of [Settings](/docs/behavior/settings.md#the-window-grid-section). The panel itself is described in [Repositories](/docs/behavior/repos.md).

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

## The grid settings

The Terminal tab's last section is "Window grid". Each number is a field with a stepper, clamped as the other Terminal fields are.

| Setting | Default | Limits | Stored as |
| --- | --- | --- | --- |
| Columns | 3 | 1 to 6 | `gridColumns` |
| Rows | 2 | 1 to 4 | `gridRows` |
| Horizontal overlap (points) | 20 | 0 to 200 | `gridHorizontalOverlap` |
| Vertical overlap (points) | 20 | 0 to 200 | `gridVerticalOverlap` |
| Group by repository | on | on or off | `gridGroupByRepo` |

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
- The arrangement covers the windows open at the click only; a tmux window opened afterwards is not placed until the button is chosen again. A minimized window is not placed either, and is not restored.
