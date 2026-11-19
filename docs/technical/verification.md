---
bkf: document
description: "How the Agentic code is verified: the one command that runs every check on this machine, what each check covers, and the areas with no automated coverage that must be treated as known gaps."
tags: [verification, gaps]
---

# Verification and known gaps

## Run everything

```bash
scripts/check.sh
```

The script runs these steps in order and stops at the first failure, printing the failing step's last output and a summary. It exits 1 on any failure:

1. `swift build`: every target, including the Markdown engine dependency.
2. `swift run AgenticFoundationRunner`: the Core checks. Each prints `PASS <name>`, or `FAIL <name>: <why>` and exits 1. They cover the notes folder: list order and filtering, create naming and collisions, read and write, delete to the Trash, id and link containment, the title rule and its marker removal, blank-note removal (`discardIfBlank`: blank, whitespace-only, with content, unknown id, traversal id), search normalization, image save, import, references, asset names, symbolic-link escapes, folder stamps (`stamps()` against `list()`, changes on rewrite, add and remove, ignored entries), and the outside-change decision (`NoteSync.decide`, one check per row and the order of the rules). The tmux groups "tmux launcher" (a recording fake runner: exact calls and their order, refusals before any process, typed failures), "tmux size" (the same fake: `-x`/`-y` only on `new-session`, never on a window or any other call), "tmux locator", "tmux real server" (a private tmux socket, killed afterwards even on failure; prints `SKIP` when tmux is not installed; it also checks that a session created with a size reports that size, and one created without reports tmux's default) and "iterm attach script" (exact text and escaping; the script is never run) cover the tmux launcher. "terminal size" covers `TerminalSize`: the default, both limits on both axes, and the clamping of negative, zero and huge values. "window placement" covers `ScreenArea` (the AppKit conversion for a primary screen, a screen to the right, above and to the left), `WindowPlacement` (every anchor, a custom point inside and outside the screen, a window larger than the screen, a secondary screen with negative coordinates, and the stored names with clamping). "iterm window scripts" covers `ITermWindowScripts`: the exact text of the list, read and set scripts, that none contains `position`, `size`, `current window`, `close`, `delete`, `select`, `activate` or `to quit`, and the parsers on normal, empty, messy and hostile text. The scripts are compared as text and never run. The repo list (`RepoStore`, `Repo`) is covered by the groups "repo session name" (the tmux name rule, with hostile names), "repo add", "repo list and persistence", "repo rename and remove", "repo unavailable", "repo corrupt file" (the bytes are compared before and after each attempt) and "repo atomic write". Each runs in a throwaway folder; the real list file is never read. The CodexBar reader is covered by "usage parser" (a sanitized sample with invented numbers, the tolerant cases, and the rejected inputs), "usage privacy" (no personal text reaches the model, and the detector is shown to find a leak), "codexbar client" and "codexbar errors" (a recording fake runner: exact arguments, no shell, the typed errors, nothing run when the executable is missing), "codexbar locator", "process timeout" (a real `/bin/sleep` with a short timeout: the child is terminated and its process is gone; a fast command is unaffected) and "usage throttle" (every refresh rule with an injected time). "usage format" covers `UsageFormat`: rounding, the bar range, the the duration text ("less than 1 min", "3 h 20 min", "1 d 8 h", and the very large and non-finite values). "usage reset" (in the same group as "usage format") covers `ResetForm`: a reset that has passed, exactly now, a NaN time, a reset later the same day, a reset on another day, and a reset a few seconds away. The sentences of the pace and the reset are App `Strings` and are not checked by the runner. "usage attention" covers the menu bar's attention state (`UsageSnapshot.needsAttention`): no pace, a pace that lasts, a session or weekly window that will not last, either provider, and an empty snapshot.
Every check runs in a throwaway folder under the system temp directory. The delete check moves one file there to the Trash and removes it again.
3. `scripts/check-file-size.sh`: the 500-line limit on Swift files.
4. `scripts/check-function-size.sh`: the 150-line limit on Swift functions.
5. `bkf validate .` at the repository root.
6. `bkf validate .` inside `repo-library/`.

Every structural limit has a baseline that can only go down, so a check cannot be passed by raising it. The roles of the targets are in [technical architecture](/docs/technical/architecture.md).

## Known gaps

No automated coverage exists for these areas. A change there is verified by hand:

- `swift test` does not run. The machine has Command Line Tools only, with no `Testing` module and no Xcode, so there is no XCTest or Swift Testing target. Logic checks use the runner until that changes.
- App-level behavior: windows, views, the Format menu, the paste hook, and the app lifecycle have no automated test. The paste decision (`ImagePaste`) reads a real pasteboard and is verified by hand.
- The Markdown engine (pinned by revision) edits and renders the notes. Its own test suite does not run here (no `Testing` module), so its behavior, including the editor's reaction to the Format menu and to pasted images, is verified by hand. The only automated check is that the app builds against it.
- The only automated check on the app beyond the build is that `scripts/restart-app.sh` builds and opens it.
- Outside changes in the app (the one-second poll, the conflict banner and its two buttons, the activation and quit hooks, the leave rule's effect on the editor) have no automated test. The decision they apply is checked by the runner; the rest is verified by hand.
- The app icon and the menu bar glyph are checked by eye only, and the app is signed ad-hoc unless `AGENTIC_CODESIGN_IDENTITY` names a certificate.
- The iTerm window itself is not tested automatically: the attach script is checked as text, and nothing runs it. Opening the window and attaching to it is verified by hand.
- The repos mode (`ReposModel`, the sidebar and the page, the mode switch and its save) has no automated test. Its tmux and iTerm behavior, the Open Claude flow and the Automation permission are verified by hand; the real tmux checks never attach a client, and nothing in the checks opens iTerm.
- The usage panel and the menu bar item (`UsageModel`, `UsageSection`, `UsageWindowDetails`, `UsageDetailView`, `MenuBarPanel`, `MenuPanelWindow`, `UsageMenuLabel`, `AppLifecycle`, `AgenticAppDelegate`) have no automated test. Their refresh rules are the throttle's and are checked by the runner, and the attention decision is checked by "usage attention", but the menu bar glyph and its warning tint, the panel, its states and popovers, the expanding rows, the polling with no window, the panel-open refresh, the closing of the main window and the quit flush are verified by hand. The panel's hiding (`orderOut` on its window) and whether the menu bar item opens it again are verified by hand only.
- The panel's launch-error alert (`PanelLaunchAlert`) and the main window's alert have no automated test; both are verified by hand, including that the alert appears with no main window open. The real CodexBar command is run only by the app, never by a check, so its output format is verified by hand against an installed CodexBar.
- The CodexBar command is never run by any check, so the real output format is not verified here: the parser is checked against a sanitized sample of the observed shape with invented values.
- The launcher's "needs attach" answer is checked with a fake runner (a client listed or not); the real tmux checks never attach a client.
- The Settings window (`SettingsView`, its tabs, `TerminalSettingsTab`, the text fields, steppers and Restore Defaults) and the saved values (`TerminalSettings`, `SettingsKeys`) have no automated test. The limits and the clamping they rely on are checked by "terminal size".
- The iTerm window size is verified by hand only: whether a window opened by iTerm takes the size of a session that Agentic created is not checked by any test, and the runner checks only the size tmux reports.
- The window position is verified by hand only: the placement flow (`ITermPlacement`: the screen under the pointer, the before and after window ids, the polling, the message on failure), the Position controls in the Settings window, and whether iTerm really moves its new window. The runner checks the geometry and the script text, not the AppleScript run. The timing of iTerm's new window is not known: how soon it appears, and whether more than one appears, is checked by hand.
