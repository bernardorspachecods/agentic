---
bkf: document
description: "Technical rules of the Agentic app: the Core and App boundary, saving, storage, sessions, usage, Lid Closed, builds and verification."
tags: [architecture, verification]
---

# Technical

The repository map is [MAP.md](/MAP.md). The sources say what the code does; this holds what they cannot.

## Core and App

- `Sources/AgenticCore/` holds logic that needs no UI framework. It imports no SwiftUI or AppKit and has no dependencies, so the runner checks it without a window. Core returns values; App models apply them.
- `AgenticFoundationRunner` is the test harness. There is no XCTest or Swift Testing target, so the checks run with Command Line Tools alone.

## State and saving

- Views send intents to main-actor models and render what they publish. Views never touch files, processes or AppleScript. Models live at app level, so the menu bar and usage work with no window open.
- Outside changes are polled, not watched. File-system event APIs are out of scope by decision.
- Text is saved 0.5 s after the last keystroke, and before the selected file changes, a note is deleted, the panel closes or loses focus, or the app resigns active or quits. A failed write keeps the text in its editor, and the next save tries again. Quit is decided in `applicationShouldTerminate`, which can still ask; `willTerminate` is too late for it.
- One model and one view edit every text file, notes included (`TextFileModel`, `TextFileView`). Every save first compares the disk text with the last loaded text: a change made outside is never overwritten. `NoteSync.save` decides what a save does.
- The side panel's open and close rules, the file list and the file selection are pure functions in Core (`SidePanelRules`, `SidePanelFiles`). The windows stay in the app.
- Sidebars are flat lists, never `DisclosureGroup` or `OutlineGroup`, which kept stale rows.

## Storage

- A note is one file in a repo's root, named by repo and id, because ids repeat across repos.
- Note and image files are read and written only inside repo roots. Links leading outside a root are refused. The one exception is the files the owner picks for the side panel, which are resolved through their symlinks when chosen and written only where they are.
- Images go in a hidden `.notes-assets/` folder in the repo root: a visible folder could collide with one the repo has, and a central folder would separate an image from its note.
- Pasting is conservative: an image that comes with text (often HTML, from a web page) pastes as text, never guessed to be a picture.
- The repo list is a JSON file under Application Support, because it describes the machine, not the notes.

## Sessions

- Prompts name no folder, source file or command: a session starts in its own worktree.
- The app drops `TMUX` and `TMUX_PANE` from `bkf`'s environment, so `bkf launch` cannot place a window beside the app's shell pane.
- The app attaches an iTerm window only when `bkf` says one is needed.
- iTerm windows are addressed by integer id, never as "the current window". Geometry changes through Accessibility (size, position, size again, then raise) when the app is trusted, and otherwise only through AppleScript `bounds`: `position`, `origin` and `size` fail on the owner's iTerm (3.7.6).
- The grid stops one pixel above the bottom of the visible screen (`ScreenArea.fromAppKit`). macOS refuses an Accessibility resize that ends on that last line, and a window already taller than its cell then keeps its height.
- iTerm is found in the system's process table, never through `NSRunningApplication`: macOS drops running apps from that list for under a millisecond after an `osascript` ends, which is when the arrangement looks, and the owner got "iTerm is not running" with iTerm open.
- Window arrangements run one at a time in `WindowArranger`. A request that arrives while one runs replaces the waiting one, so a burst runs at most the current and the latest. The CoreGraphics on-screen list says only which windows are in the current Space, the one arranged. Its bounds are never read: while Mission Control, App Exposé or Show Desktop is open, they are where macOS draws each window, not where it is. AppleScript is asked only for the tmux pane of a window id not yet classified. A window that is not tmux is asked again for 10 seconds after it first appears, then not again until it leaves the screen.
- The arrangement, auto-arrange and drag-swap flows never run AppleScript, `osascript` or a wait on the main thread. Main reads only `NSScreen` and `NSEvent`.
- The attach opens one window on the owner's default profile; a named profile flashes unstyled. The attach never closes, selects or kills a window.
- Sessions open through one queue. The caller gets the answer when `bkf launch` returns; the iTerm window is attached afterwards; the next launch waits for that attach, so no duplicate window appears.

## Usage

- Usage comes from the CodexBar command line, one call per provider. The app never copies CodexBar's providers or reads its credentials: integrations change often, so a copy goes stale.
- The printed account identity, plan and credits are never decoded, stored, logged or put in a fixture. Commands run without a shell and with a timeout.

## Lid Closed

- Lid Closed needs one sudoers file, `/etc/sudoers.d/agentic-lid-closed`, that lets the owner's user run `pmset -a disablesleep 0` and `pmset -a disablesleep 1` without a password. It is written once through the administrator password dialog. Remove it with `sudo rm /etc/sudoers.d/agentic-lid-closed`.
- The dialog is shown only by turning the switch on. Nothing else in the app or the checks installs the file or asks for a password.
- The `lidClosedEngaged` default is the marker that this app disabled sleep and must restore it. It is read once at launch and held in memory after that, so a second running copy that shares the defaults does not undo the first. The marker is written before sleep is disabled, so a crash in between is repaired at the next launch.

## Look, shortcuts and builds

- Views apply a text role, a modifier or a `DesignSystem` constant, never a raw font, color, opacity or number.
- AppKit sizes the inner views that draw a text view's text at the start of its layout. A text view that changes height during that layout, as the Markdown engine's does when a note opens, keeps them short and cuts the text until the next layout. `TextViewRelayout` asks every text view for one more layout after its frame changes.
- With the Markdown engine's text view inside its container, AppKit's scroll-to-cursor does nothing (also in the engine as of 2026-12-28), so `CaretFollow` reveals the cursor after a key press.
- The side panel's content keeps its full width, pinned to the right edge, and hiding the sidebar only narrows the window over it. Changing the content's layout together with the window frame put frames on screen where the two disagreed, which the owner saw as a flash on his real clicks.
- `Foreground` is the one place that activates the app, orders a window or sets a window level.
- The installed and debug apps share a bundle id on purpose, so they share the owner's settings. Only the exact build channel `release` is the installed app.
- The agent test copy has its own bundle id, never activates, and keeps its windows behind the owner's.
- `bkf open` asks a running copy to quit through a one-shot launchd job in the desktop session. An agent shell descends from a tmux server in launchd's `Background` session, where AppKit finds no desktop app.
- The Markdown engine is pinned by revision in `Package.swift` and `Package.resolved`; change both together.

## Verification

- `bkf check` runs the steps of `bkf.json`: `swift` (the build, then the runner), `limits` (the size and style checks), `scripts` (the install-guard and restart checks) and `documents` (`bkf validate`), each only when its inputs changed.
- Every Core or coordination behavior change needs a runner check; view changes are exempt. Limits and baselines only go down.
- Drive the app only through `scripts/agent-test-app.sh`, which builds a test copy with its own repo list. It never writes the owner's list and never takes the owner's windows. Drive only the actions a check needs.
- Never kill a running copy of the app; quit it normally.
- `bkf visual` shows a visible change before and after it. It needs Screen Recording.
