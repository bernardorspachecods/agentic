---
bkf: document
description: "What the Settings window offers (the size of the terminal windows Agentic opens, in columns and rows), when a new size applies, the default and the limits, and the known gap about iTerm."
tags: [behavior, settings, tmux, iterm]
---

# Settings

The app's Settings window (Cmd+,) holds one section, "Terminal windows". It sets the size of the tmux session that Agentic creates for a repo, and so of the terminal the owner sees when they open Claude from a repo.

## What it offers

- **Columns** and **Rows**: a text field and a stepper for each. Typing is accepted only as a number inside the limits. Submitting a number outside them moves it to the nearest limit.
- **Restore Defaults** sets both values back to the default.
- The values are saved in the user's defaults, so they stay across launches.

## When the size applies

- A new Claude session, opened from the repo page or the menu bar panel, is created at this size. A change applies to the next launch, without restarting the app.
- A session that already exists is never resized, and neither is any of its windows. Opening Claude in an existing session adds a window and passes no size, so the session keeps its size.

## Default and limits

- Default: 140 columns by 40 rows.
- Columns: 20 to 500. Rows: 5 to 200.
- The limits and the default are defined once in the app's core, `TerminalSize`. The Settings window and the launch path both use them, so an invalid size never reaches tmux.

## Known gap: iTerm

- The owner's iTerm attaches to tmux in control mode. The window that shows the session is created by iTerm, after the attach. Whether iTerm takes the session's size when it attaches is not known and has not been checked. If iTerm opens its windows at another size, check the profile's size in iTerm Settings.
- Only tmux's side is checked by the runner (the session has the size it was given). The iTerm window size is verified by hand only.
