---
bkf: document
description: "What Keep Awake does: one setting in the Keep Awake tab of Settings with three modes (never, always, while Claude is working), Never by default; the rule of each mode, the 10-second check of the Claude Code sessions in the working mode, the always mode being remembered across launches, the scope of the hold (Mac only or Mac and display), the lid-closed limit, the blue middle line of the menu bar and toolbar glyph while the Mac is held, and the known gaps."
tags: [behavior, power, sessions, settings]
---

# Keep Awake

Keep Awake stops the Mac from sleeping when it is idle. It works with no external process: the app holds one IOKit power assertion, which the system shows as "Agentic Keep Awake" in `pmset -g assertions`.

## The setting: three modes

The Keep Awake tab in Settings (the cup icon) holds one choice, "Keep the Mac awake":

- **Never** (the default): the Mac is never held awake by Agentic.
- **Always**: the Mac is kept awake whatever the Board shows, from launch until the owner chooses another mode.
- **While Claude is working**: the Mac is kept awake while at least one Claude Code session is `busy`, with or without the main window open. A session is busy while its agent works and while a command it left running in the background is still alive. Every session on the Mac counts, however it was started, headless agents included; a session that is idle or waiting for the owner does not. Once none is busy, the Mac sleeps normally again.

The three modes exclude each other: the choice is one stored value. The rule is `KeepAwake.isAwake` in Core, and the app only applies it.

## Remembered across launches

The chosen mode is saved in the user's defaults, so it stays across launches. Choosing "Always" therefore keeps the Mac awake from the next launch on, until the owner changes the mode. "Never" and "While Claude is working" start the same way.

## How the working mode reads the sessions

Only in this mode, every 10 seconds and off the main actor, the app runs `claude agents --json --all` (the `claude` found on the login shell's `PATH`) and counts the rows whose status is `busy` (`ClaudeSessionStatuses.busyCount`). Claude Code reports a session with a live background command as `busy` there. In the other two modes nothing is run. A missing CLI, a failed or timed-out command and an unreadable answer count as zero.

The command is the source because `bkf` keeps no working state: it dropped its task store, and its per-pane state only says whether a pane can receive a message.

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

While the hold is in place (the rule says the Mac is kept awake and the system accepted the hold), the middle stroke of the app's glyph takes the system accent color (blue by default, the same color as the usage gauges and as other apps' active states), in the menu bar item and in the main window's sidebar toolbar, left of the sidebar button. The outer strokes keep the template's look: black on a light menu bar, white on a dark one. While the Mac is not held, both places show the plain glyph. A hold the system refused does not turn the line blue, and the change shows at once, without a relaunch.

## The limit: a closed lid

Closing the lid of a MacBook on battery still puts it to sleep. Keep Awake prevents idle sleep only. The Settings tab says this under the scope.

## Known gaps

- In the working mode the sessions are read every 10 seconds, so a session is held, and released, with that delay.
- Codex and Antigravity sessions never count.
- A background command that never ends, such as a development server, keeps its session busy, so the Mac stays awake until the command or the session ends. Nothing ends the hold by time.
- The "Always" mode holds the Mac awake even when no agent runs, until the owner changes it; nothing reminds the owner that it is on.
- Whether the assertion holds during a real idle period, and how `pmset -g assertions` shows it, is verified by hand only. The tab, its footers and the blue line of the glyph are verified by hand only. See [verification](/docs/technical/verification.md).
