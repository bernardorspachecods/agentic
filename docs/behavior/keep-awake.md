---
bkf: document
description: "What Keep Awake does: one setting in the Keep Awake tab of Settings with three modes (never, always, while a task is working), Never by default; the rule of each mode, the 10-second check of the Board in the working mode, the always mode being remembered across launches, the scope of the hold (Mac only or Mac and display), the lid-closed limit, the blue middle line of the menu bar and toolbar glyph while the Mac is held, and the known gaps."
tags: [behavior, power, board, settings]
---

# Keep Awake

Keep Awake stops the Mac from sleeping when it is idle. It works with no external process: the app holds one IOKit power assertion, which the system shows as "Agentic Keep Awake" in `pmset -g assertions`.

## The setting: three modes

The Keep Awake tab in Settings (the cup icon) holds one choice, "Keep the Mac awake":

- **Never** (the default): the Mac is never held awake by Agentic.
- **Always**: the Mac is kept awake whatever the Board shows, from launch until the owner chooses another mode.
- **While a task is working**: the Mac is kept awake while at least one stored task is in the Board's "Working" column, with or without the main window open. Once no task is in Working, the Mac sleeps normally again.

The three modes exclude each other: the choice is one stored value. The rule is `KeepAwake.isAwake` in Core, and the app only applies it.

## Remembered across launches

The chosen mode is saved in the user's defaults, so it stays across launches. Choosing "Always" therefore keeps the Mac awake from the next launch on, until the owner changes the mode. "Never" and "While a task is working" start the same way.

## How the working mode reads the tasks

The folder of stored tasks is read only while the mode is "While a task is working". In that mode the app reads it on its own timer, every 10 seconds, off the main actor. It does not depend on the Board, so it works while the Board is not shown. A task that becomes Working is therefore held within about 10 seconds, not at once, and a task that leaves Working is released with the same delay. In the other two modes nothing reads the folder. A folder that cannot be read counts as zero working tasks.

## Scope

The same tab has a second setting, "Scope", below the mode:

- **Mac only** (the default): idle system sleep is prevented, and the display may sleep.
- **Mac and display**: idle display sleep is prevented too, so the display stays on.

The scope is saved in the user's defaults too. A change applies at once to a hold that is active.

## The hold itself

- At most one assertion exists at a time. A change of scope replaces it. It is released when the mode says the Mac is not to be kept awake, and when the app quits.
- If the system refuses the assertion, nothing is held and the Settings tab says "Could not keep the Mac awake." under the mode, so the tab never claims the Mac is awake when it is not.
- If the app process ends without releasing it, the system releases the assertion.

## The glyph: the blue middle line

While the hold is in place (the rule says the Mac is kept awake and the system accepted the hold), the middle stroke of the app's glyph takes the system accent color (blue by default, the same color as the usage gauges and as other apps' active states), in the menu bar item and at the leading side of the main window's toolbar. The outer strokes keep the template's look: black on a light menu bar, white on a dark one. While the Mac is not held, both places show the plain glyph. A hold the system refused does not turn the line blue, and the change shows at once, without a relaunch.

## The limit: a closed lid

Closing the lid of a MacBook on battery still puts it to sleep. Keep Awake prevents idle sleep only. The Settings tab says this under the scope.

## Known gaps

- In the working mode, the folder is read every 10 seconds, so a task moved to Working is held with that delay, and a task that leaves Working is released with it.
- A task left in Working (for example after a crash of its agent) keeps the Mac awake in the working mode until the task changes. Nothing ends the hold by time.
- The "Always" mode holds the Mac awake even when no task runs, until the owner changes it; nothing reminds the owner that it is on.
- Whether the assertion holds during a real idle period, and how `pmset -g assertions` shows it, is verified by hand only. The tab, its footers and the blue line of the glyph are verified by hand only. See [verification](/docs/technical/verification.md).
