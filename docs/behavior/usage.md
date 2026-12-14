---
bkf: document
description: "What the menu bar usage panel shows: the Claude, Codex and Antigravity session and weekly usage, each read on its own from the CodexBar command line, which providers are shown and the Codex sign-in from Settings, the expandable rows with their reset time, each failure state, the refresh and retry rules, and the known gaps."
tags: [behavior, usage, codexbar]
---

# Usage panel

The menu bar item shows how much of the Claude, Codex and Antigravity usage is spent. Clicking it opens a panel with that usage, the session shortcuts described in [repos](/docs/behavior/repos.md), and the Claude and Codex actions. Usage is not shown in the main window. The numbers are CodexBar's, read through its command line; Agentic asks no provider itself.

## Navigation map

| What you are looking for | Section |
| --- | --- |
| What the menu bar item and its glyph do | [The menu bar item](#the-menu-bar-item) |
| The rows of usage, the menu bar action and the actions of the panel | [What the panel shows](#what-the-panel-shows) |
| Which providers are shown | [Choosing the providers](#choosing-the-providers) |
| How to sign in to Codex again | [Signing in to Codex again](#signing-in-to-codex-again) |
| What a window's expanded details say | [Details](#details) |
| What each failure state shows | [States](#states) |
| How often the numbers refresh | [When it refreshes](#when-it-refreshes) |
| Where the numbers come from and what they are not | [Where the numbers come from and what they are](#where-the-numbers-come-from-and-what-they-are) |
| What is not covered, and why | [Known gaps](#known-gaps) |

## The menu bar item

- Shown whenever the app runs. The label is the app's glyph (`MenuBarIcon.svg`): no number appears in the menu bar, and the glyph does not change with usage. Its middle stroke is blue while Keep Awake holds the Mac; see [Keep Awake](/docs/behavior/keep-awake.md).
- The app is not menu-bar-only: its Dock icon and its main window stay. Closing the main window does not quit the app.

## What the panel shows

From top to bottom:

1. The usage:
   - One row per provider chosen in Settings, Claude, Codex, then Antigravity (see [Choosing the providers](#choosing-the-providers)). Each row has its name and two bars, "Session" (the 5 h session window) and "Weekly" (the weekly window), with the spent percentage as a whole number. A bar is clamped to 0 to 100; the number is not.
   - The rows are collapsed: a window shows only its label, its spent percentage and its bar. No pace text is shown in a collapsed row.
   - A window that would be spent before its reset at the current rate shows the warning color on its bar and its percentage. Nothing else in the row changes color. Agentic applies this one rule to every provider, because CodexBar reports a pace for only some of them. Below 5% spent a window never warns: the percentages are whole numbers, so a rate taken from the first few is noise.
   - Colors are system colors only.
   - Clicking a window row (the label line or the bar) expands it in place, and clicking again collapses it. A chevron at the leading edge of the label shows that the row expands, and it turns when the row is open. Several rows may be open at once, and the panel grows and shrinks with its content. The panel does not remember which rows were open: it hides when an action closes it, when the owner clicks elsewhere or presses Escape, and it always opens with every row collapsed.
   - The expanded details of a window, in secondary style, are its reset: "Resets in 3 h 20 min (5:10 AM)" when the window resets on the same day, and "Resets in 4 d 2 h (Sat, Nov 24, 1:15 PM)" when it resets on another day. A reset time that has passed reads "Resets now", and a window CodexBar reports with no reset (one that is not in use yet) reads "No reset time yet". The panel shows no wording about the expected pace: it only drives the warning color.
2. A divider, then a header named for the menu bar action the owner chose in [Settings](/docs/behavior/settings.md): "Open Claude", "Start Task" or "New Note" (Start Task by default), with one button per repo, labeled with the repo's name. The action changes the panel at once. "Open Claude" opens the repo's session at once, as described in [repos](/docs/behavior/repos.md#open-claude). "Start Task" and "New Note" close the panel and open the New To-do form in its floating panel (item 3) on the Task or Note choice, with that repo chosen. A button is disabled for a repo whose folder is missing; Open Claude's also while a launch runs, and the other two also while the form's sheet is open or a start runs. With no repos the panel shows the text "No repos yet. Add them in Settings."
3. A divider, then the other two actions as buttons, "Start Task…", "New Note…" and "Open Claude…" without the one that is the header, in that order. Each closes the panel and opens the [New To-do](/docs/behavior/board.md#actions) form in its own floating panel on its choice. It names no repository: a closed panel opens on the default one, and an open panel keeps the one it has. The rule is in [New To-do](/docs/behavior/board.md#actions). The panel is centered under the pointer and above other apps. Clicking another window keeps it open with its form, and it floats again when clicked. It does not select the Board section, bring the main window forward or open it, and it takes the keys at once. The form is the one the toolbar "+" opens on Board, with the same four choices, Note and Claude included; the panel's Note is described under [New To-do](/docs/behavior/board.md#actions). Each button is disabled while no repo folder exists, and also while a form's sheet is open or a start runs. Last, "Arrange Windows", which closes the panel and places the iTerm windows that show a tmux session in a grid, as [Window grid](/docs/behavior/window-grid.md) describes. The panel has no Quit button: the app quits with Cmd+Q or from its Dock menu, and closing the main window does not quit it.

The panel closes as soon as one of its actions is chosen. A failed launch is then shown as a native alert, which needs no main window. See [repos](/docs/behavior/repos.md).

## Choosing the providers

The Models tab of Settings has one toggle per agent (Claude, Codex) under "Agents", described in [Settings](/docs/behavior/settings.md#the-models-tab). The panel shows a row for each agent that is on, and the same choice governs starting tasks: an agent that is off is not offered in the start options of the [board](/docs/behavior/board.md).

- Claude is on and Codex is off by default. The choice is saved under the Settings keys `usageShowsClaude` and `usageShowsCodex` and applies to the panel and the start options at once.
- At least one stays on: the toggle of the only agent still on is disabled. A stored pair with both off reads as the default.
- With one agent on, the start options hide the Agent choice and keep its model and effort. A start slot whose agent is off uses the first agent that is on, with that agent's remembered model and effort.
- Antigravity (agy) has its own toggle under "Agents", off by default and saved under `usageShowsAntigravity`. It only adds a panel row: Agentic does not start tasks with it. Its row is the Gemini limits; the limits of the other models it offers are in the popover.
- Only the providers shown are read, and turning one on reads it at once. The rule is `UsageVisibility` in Core.

## Signing in to Codex again

When the Codex sign-in expires, CodexBar reports Codex as failed (see [States](#states)). Under "Codex sign-in" in the Models tab:

- **Sign In to Codex Again…** opens a new iTerm window and types `codex login` in the owner's login shell. The owner finishes the sign-in in the browser, then chooses Refresh in the panel. The window stays open, so the result of the command is visible. The Codex command line is looked for in `/opt/homebrew/bin` and `/usr/local/bin`; when it is not found, or iTerm cannot be driven, the section's footer says so.
- **Open CodexBar** opens the CodexBar app, for when CodexBar reads Codex from the OpenAI web dashboard rather than from the Codex command line: that sign-in is CodexBar's own.

Agentic never reads or writes the Codex sign-in itself; it only starts the command. The script is `CodexLogin` in Core.

## Details

Clicking a provider's name opens a popover. It keeps only what the rows do not show:

- the extra windows CodexBar reports (for example a model-scoped weekly limit), each with its spent percentage and its reset, in the same wording as the expanded rows;
- "Estimate" when CodexBar does not report the data as exact;
- the reason for the last failure, when the last refresh failed;
- a "Refresh" button.

## States

Each provider has its own state: a provider that fails or is slow never changes another's row.

- **No data yet**: a progress indicator with "Reading usage…".
- **Last read failed, with earlier values**: the row keeps the last good values and shows their age beside the name ("12 min ago"). The popover gives the reason. Values older than 15 minutes show their age even with no failure, for example just after the Mac wakes.
- **Last read failed, with no earlier values**: the provider has no row, because a line that only says it failed is noise. Its reason is under its toggle in the Models tab of Settings, and the app keeps retrying. Only when no provider has anything to show do the rows appear with their reasons, so that the panel is never blank.
- The reasons are: CodexBar could not read the provider (an expired sign-in, for example), it is not set up in CodexBar, the command failed or did not respond in time, or its output has no 5-hour and no weekly window.
- **CodexBar not installed**, with no earlier values: the panel shows "CodexBar not installed" and a button that opens https://codexbar.app/ in the browser.

The text CodexBar writes to explain a failure is never shown, because it may contain account text.

## When it refreshes

The rules apply to each provider on its own, and are `UsageReading` in Core.

- At launch, and then every 5 minutes for as long as the app runs. This does not depend on whether the app is active or whether a window is open. The reason: Agentic is mostly used as a menu bar item, which is rarely the active app, so a refresh that waited for activation would leave the panel's numbers and warning colors stale while the user works elsewhere.
- After a failure, sooner: 1 minute later, then 2, then 4, and never more than 5. A passing failure clears quickly, and a lasting one costs no more than the normal rate.
- When the panel opens, if the last read started at least 60 seconds ago.
- "Refresh" in a popover, if the last read started at least 30 seconds ago.
- Never two at once for one provider. While a read runs, the previous values stay on screen.

## Where the numbers come from and what they are

- The command is `codexbar usage --provider <name> --json`, one call per provider shown, with the CodexBar executable found in the usual install locations. Do not join providers in one call: the slowest or the broken one would then decide for all. Agentic does not read CodexBar's configuration, credentials, cookies or keychain. Account identity, plan and credit fields in the output are not decoded and never reach the screen, storage or logs.
- A window is recognized by its length, never by its place in the output: 5 hours is "Session" and 7 days is "Weekly". CodexBar moves windows between its fields, so a fixed place shows the wrong limit under a correct label.
- The percentages and reset times are CodexBar's.

## Known gaps

- Depends on CodexBar being installed and configured with the providers shown. Without it the panel shows only the states above.
- The output format is not a contract. It was verified against CodexBar 0.84.0; a different version may change the fields, and then the read fails as not recognized rather than showing a guess. Antigravity's row also depends on CodexBar titling its windows "Gemini …".
- Each read is a network call made by CodexBar. Its Claude read was measured at 10 to 12 seconds on an idle Mac, so the limit of a read is 60 seconds.
- The numbers can be a few minutes old, because CodexBar reports its own last fetch.
- The reset line's relative part is written by the app ("3 h 20 min"), but its absolute time and weekday follow the system locale.
- A provider that CodexBar could not read does not say why, because CodexBar's error text may hold account details. An expired sign-in is the usual reason, but the app cannot tell it apart from others.
- Whether `codex login` fixes a failed Codex depends on where CodexBar reads Codex from (the Codex command line or the web dashboard); the app cannot tell which.
- The menu bar item and the panel have no automated test. See [verification](/docs/technical/verification.md). Behavior of the menu bar item (its glyph, the panel opening and closing, the header and buttons of each menu bar action) is verified by hand only. Which rows and buttons are enabled is one Core rule (`MenuBarAction.isEnabled`), checked by the runner.
