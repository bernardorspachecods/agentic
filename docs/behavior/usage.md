---
bkf: document
description: "What the menu bar usage panel shows: the Claude and Codex session and weekly usage from the CodexBar command line, the expandable rows with their reset time, the attention icon, each failure state, the refresh rules, and the known gaps."
tags: [behavior, usage, codexbar]
---

# Usage panel

The menu bar item shows how much of the Claude and Codex usage is spent. Clicking it opens a panel with that usage, the session shortcuts described in [repos](/docs/behavior/repos.md), and an action to open Agentic. Usage is not shown in the main window. The numbers are CodexBar's, read through its command line; Agentic computes nothing from the provider itself.

## The menu bar item

- Shown whenever the app runs. The label is an SF Symbol only: no number appears in the menu bar.
- A normal symbol, or an attention symbol (a warning triangle, in the warning color where the system allows it) when any window of any provider will not last until its reset. A session or weekly window with a pace that will not last counts. A window without a pace never does.
- With no data yet, or when the last refresh failed with nothing cached, the normal symbol shows.
- The app is not menu-bar-only: its Dock icon and its main window stay. Closing the main window does not quit the app.

## What the panel shows

From top to bottom:

1. The usage:
   - Two rows, Claude then Codex. Each row has its name and two bars, "Session" (the 5 h session window) and "Weekly" (the weekly window), with the spent percentage as a whole number. A bar is clamped to 0 to 100; the number is not.
   - The rows are collapsed: a window shows only its label, its spent percentage and its bar. No pace text is shown in a collapsed row.
   - A window whose pace says it will not last to its reset shows the warning color on its bar and its percentage. Nothing else in the row changes color, and a pace that is above expectation but will last stays in the normal colors.
   - Colors are system colors only.
   - Clicking a window row (the label line or the bar) expands it in place, and clicking again collapses it. A chevron at the leading edge of the label shows that the row expands, and it turns when the row is open. Several rows may be open at once, and the panel grows and shrinks with its content. The panel does not remember which rows were open: it hides when an action closes it, when the owner clicks elsewhere or presses Escape, and it always opens with every row collapsed.
   - The expanded details of a window, in secondary style, are its reset: "Resets in 3 h 20 min (5:10 AM)" when the window resets on the same day, and "Resets in 4 d 2 h (Sat, Nov 24, 1:15 PM)" when it resets on another day. A reset time that has passed reads "Resets now". The panel shows no wording about the expected pace: the pace only drives the warning color.
2. A divider, then the header "Open Claude" with one button per repo, labeled with the repo's name. A button is disabled for a repo whose folder is missing and while a launch runs. With no repos the panel shows the text "No repos yet. Add them in Settings."
3. A divider, then "Open Agentic" (brings the main window forward on the section last shown, and reopens it if it was closed) and "Open Board" (the same window, on the Board section). The panel has no Quit button: the app quits with Cmd+Q or from its Dock menu, and closing the main window does not quit it.

The panel closes as soon as one of its actions is chosen. A failed launch is then shown as a native alert, which needs no main window. See [repos](/docs/behavior/repos.md).

## Details

Clicking a provider's name opens a popover. It keeps only what the rows do not show:

- the extra windows CodexBar reports (for example a model-scoped weekly limit), each with its spent percentage and its reset, in the same wording as the expanded rows;
- "Estimate" when CodexBar does not report the data as exact;
- the reason for the last failure, when the last refresh failed;
- a "Refresh" button.

## States

Each state is visible; none is silent.

- **CodexBar not installed**: the panel shows "CodexBar not installed" and a button that opens https://codexbar.app/ in the browser.
- **Command failed, timed out, unrecognized output or no known provider**: the panel shows "Usage unavailable". Its popover gives the reason: the exit code for a failed command, "CodexBar did not respond in time." for a timeout, and a message for the other two. The last good values stay above the line when there are any.
- **No data yet**: a progress indicator with "Reading usage…".
- **Provider missing from the result** (not set up in CodexBar): that row shows "Not set up in CodexBar".

The text CodexBar writes to explain a failure is never shown, because it may contain account text.

## When it refreshes

- At launch, and then every 5 minutes for as long as the app runs. This does not depend on whether the app is active or whether a window is open. The reason: Agentic is mostly used as a menu bar item, which is rarely the active app, so a refresh that waited for activation would leave the attention symbol stale while the user works elsewhere.
- When the panel opens and the data is older than 60 seconds. This counts as a manual request.
- "Refresh" in the panel or a popover, if the last refresh started more than 30 seconds ago.
- Never two at once. While a fetch runs, the previous values stay on screen. An automatic refresh waits at least 5 minutes after the last start.

The fetch runs off the main thread. The refresh rules are `UsageThrottle` in Core, and every path (launch, timer, panel open, the buttons) asks it first.

## Where the numbers come from and what they are

- The command is `codexbar usage --provider both --json`, run by the app with the CodexBar executable found in the usual install locations. Agentic does not read CodexBar's configuration, credentials, cookies or keychain. Account identity, plan and credit fields in the output are not decoded and never reach the screen, storage or logs.
- The percentages, reset times and pace figures are CodexBar's. Agentic uses the pace only to decide whether a window will last to its reset (the warning color).

## Known gaps

- Depends on CodexBar being installed and configured with Claude and Codex. Without it the panel shows only the states above.
- The output format is not a contract. It was verified against CodexBar 0.84.0; a different version may change the fields, and then the panel shows "Usage unavailable" or a missing provider rather than a guess.
- Each refresh is a network call made by CodexBar. While the app runs, that is one call every 5 minutes.
- The numbers can be a few minutes old, because CodexBar reports its own last fetch.
- The reset line's relative part is written by the app ("3 h 20 min"), but its absolute time and weekday follow the system locale.
- The menu bar item, the panel and the attention symbol have no automated test; the attention test itself is checked by the runner. See [verification](/docs/technical/verification.md). Behavior of the menu bar item (its symbols, the panel opening and closing, and whether the system applies the warning tint to the label) is verified by hand only.
