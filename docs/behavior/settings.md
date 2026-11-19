---
bkf: document
description: "What the Settings window offers: a tabbed window (today one Terminal tab with the size of the terminal windows Agentic opens, in columns and rows, and where the new iTerm window appears), when a change applies, the defaults and limits, how to add a tab, and the known gaps about iTerm."
tags: [behavior, settings, tmux, iterm]
---

# Settings

The app's Settings window (Cmd+,) is a tabbed window in the system's style, with a row of icon-and-title tabs. Its one tab, "Terminal", holds the section "Terminal windows". It sets the size of the tmux session that Agentic creates for a repo, and so of the terminal the owner sees when they open Claude from a repo, and where the new iTerm window appears.

## The tabs

- The window shows its tabs in its toolbar area. The window title is the selected tab's name, and the window's width is fixed while its height follows the selected tab.
- The selected tab is remembered across opens of the window. A missing or unknown stored value selects the first tab.
- **Terminal** is the only tab today. It holds the settings described below.

## What the Terminal tab offers

- **Columns** and **Rows**: a text field and a stepper for each. Typing is accepted only as a number inside the limits. Submitting a number outside them moves it to the nearest limit.
- **Position**: a menu with "Let iTerm decide" (default), "Center", "Top left", "Top right", "Bottom left", "Bottom right" and "Custom". Custom shows **X** and **Y** fields, in points from the top-left corner of the screen the owner is using. They take the same typing rules as Columns and Rows, and a value is kept between 0 and 20000.
- **Restore Defaults** sets the size and the position back to their defaults.
- The values are saved in the user's defaults, so they stay across launches.

## When the size applies

- A new Claude session, opened from the repo page or the menu bar panel, is created at this size. A change applies to the next launch, without restarting the app.
- A session that already exists is never resized, and neither is any of its windows. Opening Claude in an existing session adds a window and passes no size, so the session keeps its size.

## Where the iTerm window appears

- The position applies only to a **new** iTerm window that Agentic opens for a session, and only when that launch actually opens one. A tab added to a window that is already attached is never moved.
- The screen is the one that contains the mouse pointer at the moment of the click (the main screen when none does). The position is measured on that screen, and a window that would not fit is moved back so it stays inside the screen's visible area (below the menu bar, above the Dock).
- Corner and center positions keep a 24 point margin from the screen's edges. The window keeps the size that the columns and rows set.
- The position is read at every launch, so a change applies to the next launch without a restart.
- Agentic does not move, resize, raise or close any other window, and it never changes a window it did not just see appear.

## Adding a tab

For contributors: a tab is one case in the `SettingsTab` enum (`SettingsView.swift`), with its title in `Strings`, its SF Symbol name, and one line in its `view` switch that returns its content view. Nothing else lists the tabs. A tab must hold real settings: no placeholder or empty tabs.

## Default and limits

- Default: 140 columns by 40 rows. Default position: "Let iTerm decide".
- Columns: 20 to 500. Rows: 5 to 200. Custom X and Y: 0 to 20000.
- The limits and the defaults are defined once in the app's core, `TerminalSize` and `WindowPlacement`. The Settings window and the launch path both use them, so an invalid size or position never reaches tmux or iTerm.

## Known gaps: iTerm

- The owner's iTerm attaches to tmux in control mode. The window that shows the session is created by iTerm, after the attach. Whether iTerm takes the session's size when it attaches is not known and has not been checked. If iTerm opens its windows at another size, check the profile's size in iTerm Settings.
- Only tmux's side is checked by the runner (the session has the size it was given). The iTerm window size is verified by hand only.
- The window appears at iTerm's own position first and is then moved, and moved again once it has reached its final size, so it may jump briefly (twice).
- Agentic looks for the new window for at most 5 seconds. If iTerm has not shown it by then, nothing is moved and no message is shown.
- A window the owner opens by hand during those seconds, while the position is being applied, could be moved.
