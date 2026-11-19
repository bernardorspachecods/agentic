---
bkf: document
description: "Technical architecture of the Swift code: the boundary between the Core and App targets, who coordinates state, and where notes live."
tags: [architecture, swift]
---

# Technical architecture

The repository map is [MAP.md](/MAP.md). This document holds the rules that span the targets.

## Navigation map

| If you need... | Section |
| --- | --- |
| What belongs in Core and what in the App | [Core and App boundary](#core-and-app-boundary) |
| Who owns state and how saving is decided | [Coordination](#coordination) |
| How notes are stored on disk | [Storage](#storage) |
| Where the repo list lives and how it is protected | [Repo list](#repo-list) |
| How a Claude session is opened in tmux | [tmux launcher](#tmux-launcher) |
| Where the usage numbers come from | [Usage from CodexBar](#usage-from-codexbar) |
| Models shared by the window and the menu bar, and the polling rule | [App-level models, menu bar and usage](#app-level-models-menu-bar-and-usage) |
| How the look of every view stays one design | [Styles](#styles) |
| Which document owns a rule | [Where each rule lives](#where-each-rule-lives) |
| Why image paste is conservative | [Paste rule and its reason](#paste-rule-and-its-reason) |
| What the app depends on | [Dependencies](#dependencies) |

## Core and App boundary

- Logic that needs no UI framework belongs in `Sources/AgenticCore/`. It must not import SwiftUI or AppKit, so the runner can exercise it without a window.
- `Sources/AgenticApp/` is the macOS SwiftUI layer. It holds the app entry point, windows, and views, and it is the only target that depends on the Markdown engine.
- `Sources/AgenticFoundationRunner/` runs the Core checks as a process. It is the place for logic checks, because the local toolchain has no `Testing` module.

## Coordination

- Views send intents to a model and render the state it publishes. Views do not scan folders, read or write files, or change stored state directly.
- The model that coordinates the app lives in the App target and runs on the main actor. Logic that can be expressed without UI goes to Core and returns values, which the model applies to its state.
- Saving rule: the editor's text is written after a 0.5 s pause in typing, and immediately before the selection changes, a note is created or deleted, or the app resigns active or quits. A note whose text has not changed since it was read or last written is never written. If a write fails, the selection stays where it is so the text is not lost.
- Outside changes are polled, not watched: while the app is active the model reads the stamps of every repo's notes (`RepoNotesLibrary.stamps()`, names and modification dates) and which repo folders exist once per second, and compares the repo list it was given with the one it holds. Polling was chosen over file-system events because it is simple and robust for files rewritten in place, and file-system event APIs are out of scope by decision. It reads no note content unless the open note's own stamp changed.

## Storage

- Files are the single source of truth for notes. The app keeps no separate database or copy of note content; anything it caches is derived and can be rebuilt from the files.
- The app stores no note data outside the repositories' roots, so the notes stay readable without Agentic. The app reads no notes folder other than those roots.
- A note is one file directly in a repo's root; [which names are notes](/docs/behavior/notes.md#which-files-are-notes) is a behavior rule. A note's id is its file name without the extension, and an id is only unique inside one repo, so the app always names a note by repo and id together.
- Deletion moves a note with content to the Trash (`FileManager.trashItem`) and never removes it permanently. One exception: `NotesFolder.discardIfBlank` removes a blank note permanently (empty or whitespace only). A blank note holds nothing to keep, and blank files in the Trash would only be noise. The model calls it only for a note the app created in the same session, because the other notes are files the user or a program made on purpose. No other code removes a note file.
- Containment: every id is resolved, symbolic links included, and must stay inside the repo's root. An id that is not a notes name, or a note that is a link leading outside, is refused with a typed error or `nil`. A repo that is missing is an error for operations on it and is left out of listings, so one broken repo never hides the others.
- Images live in a folder under the root that belongs to the scheme: `assets/` for the default scheme and a hidden `.notes-assets/` in a repo's root. A visible `assets/` in a repo could collide with a folder the repo already has, and a central folder would separate the image from the note. The folder is never listed as a note. Image paths are relative (`<folder>/<name>`), with no spaces or uppercase, and are written as standard Markdown (`![](…)`). Saving an image never creates a repo's folder.

## Repo list

- The list of code repos is in Core: `RepoStore` (one JSON file, `Agentic/repos.json` under Application Support) and `Repo`. The list is not stored with the notes because it describes the user's machine, not their notes; it is a file so that people and agents can read it.
- A corrupt list file throws `corruptFile` on every operation and is never overwritten, reset or backed up automatically. Overwriting it would lose the user's list without a warning; the user repairs or removes it by hand.
- "Same directory" has one definition (`Repo.canonicalPath`: standardized, symbolic links resolved). Duplicate checks and stored paths both use it.
- The session name (`Repo.sessionName`) is defined once in `Repo`. Each repo gets an id whose first six characters no other repo has, so same-name repos get different session names.
- `add` and `remove` never touch the repo's directory. A repo whose directory is gone stays in the list (`isAvailable` is false).

## tmux launcher

- Each repo gets its own tmux session (`Repo.sessionName`), so one repo's `claude` windows never mix with another's and a session can be found from the repo alone.
- `TmuxLauncher` (Core) creates the session when it is missing, otherwise adds a window in the repo's directory, types the command into the new window only, and reports whether a client displays the session (`needsAttach`). Its tmux calls are argument arrays, never shell strings, so the directory and session are never interpreted. It uses only `has-session`, `new-session`, `new-window`, `send-keys`, `list-clients` and the read-only `list-panes`: it never kills, detaches or attaches, because those would end the user's work.
- Before `open`, `TmuxLauncher.displayedPaneNumbers` asks whether the repo's session exists and a client displays it (the same `needsAttach` answer, not a second rule) and returns the numbers of its panes (`list-panes -s -t =<session> -F '#{pane_id}'`, `%36` is 36), else nil. It is the only use of `list-panes`, and it writes nothing.
- Refusals happen before any process starts: a session name outside `agentic-[a-z0-9-]+` (`TmuxSessionName`, defined once; this is what keeps `main` and any name with `:` or `.` out of reach), a missing directory, a missing binary. A child environment without `TMUX` means tmux cannot pick up the caller's own server by accident.
- The window size is set only where a session is created: `new-session -d -x <columns> -y <rows>`, when `TmuxLauncher` is given a `TerminalSize`. Adding a window passes no size, and nothing resizes an existing session. The size is set here, not with AppleScript, because the owner's iTerm creates its own window after attaching in control mode, so the window Agentic would size is the wrong one. Whether iTerm adopts the session's size is a known gap, see [Settings](/docs/behavior/settings.md).
- `TerminalSize` (Core) holds the limits (columns 20 to 500, rows 5 to 200) and the default (140 by 40). It is the only way to build a size, by clamping, so an invalid value cannot reach tmux. The Settings window (App) stores the two values in user defaults, and `ReposModel` reads them through `TerminalSettings` on every launch.
- `TmuxLocator` checks the usual install paths, because a GUI app does not inherit the shell's PATH.
- `ITermAttach.script` is text only: one new iTerm window, on the owner's default iTerm profile (never a named one: in control mode iTerm shows the window that runs the attach before the tmux window replaces it, and a different profile would flash unstyled), attached to the session. In control mode that window only carries tmux's own text ("tmux mode started / Command Menu") while the real windows open, and for one frame when the session ends, so the same script sets that one session's text color to its background color. The tmux windows iTerm opens keep their own colors. Known gap: if the attach itself fails, its error text in that window is invisible too. It never closes, selects or kills windows, and it does not run here; `ITermPlacement` (App) runs it when the launch needs an attach.
- Where the new window appears is set by `WindowPlacement` (Core): `.system` (iTerm decides), an anchor, or a custom point. `ScreenArea` (Core) is the visible area of one screen in iTerm's coordinates, converted from AppKit once (`ScreenArea.fromAppKit`). The clamping and the anchors are computed only there, so the App does no geometry of its own. `ITermWindowScripts` (Core) is the text of the list, read and set scripts and the parsers for what they print.
- Joining the repo's window: iTerm puts a new tmux window (control mode, "tabs in the existing window") into its selected window, and only while iTerm is the active app. So when the session is already displayed, `ReposModel.openClaude` asks `displayedPaneNumbers` first, then `ITermFocus` (App) runs `ITermWindowScripts.windowShowingTmuxPanes` (read only: the id of the first window with a session whose variable `tmuxWindowPane` is one of the pane numbers; only integers are inserted) and `ITermWindowScripts.selectWindow` (`activate` and `select window id N`), then waits a quarter of a second with `Task.sleep` before the tmux window is created. It does nothing when iTerm is not running (the scripts would start it), and every failure is swallowed: the launch continues as without it. The attach path for a session no client displays is unchanged. The user-facing rules and gaps are in [repos](/docs/behavior/repos.md#open-claude).
- iTerm's window geometry is changed only through `bounds`. The `position`, `origin` and `size` properties of iTerm's dictionary fail on the owner's iTerm (3.7.6), so they are never used. Windows are always addressed by their integer `id`, never as "the current window".
- Placement (`ITermPlacement`, App): the screen area is read at the click, before any await. The window ids are listed before the attach script, and after it only the ids that were absent before are read and moved. Those ids are the only windows Agentic touches, so a window the owner already has is never moved. The new ids are looked for about every 150 ms for at most 5 seconds, and each is moved as soon as it is seen; the search ends after 1.5 seconds without a new window. The window that shows a tmux session is created after the attach and is then resized to the session's size, so every placed window is placed once more at the end, with its final size. Each poll is a `Task.sleep`, so the main thread is never blocked. A placement problem is shown as a message and never undoes or blocks the launch.

## Usage from CodexBar

- Agentic reads the usage that the CodexBar command line prints (`codexbar usage --provider both --json`). It does not copy CodexBar's provider code and does not read its credentials, cookies or config: the data sources and credentials stay in the CodexBar app, and provider integrations change often, so a copy would go stale.
- The command is run with exactly those arguments, through the process seam (`ProcessRunning`), never through a shell. It has a 20 s timeout: the child is sent SIGTERM and, if it is still running after 2 s, SIGKILL (a child that ignores SIGTERM cannot hang the app), and the call throws `ProcessTimedOut`, which `CodexBarUsage` maps to `timedOut`. Tmux calls pass no timeout and behave as before.
- The executable is found by `CodexBarLocator`, which lists the usual install paths because a GUI app does not inherit the shell's PATH. "Is this path runnable" is `ExecutableFile.isRunnable`, shared with `TmuxLocator`.
- Privacy rule: the printed JSON also holds account identity, plan, credits and reset-credit ids. None of it is decoded, stored, logged or put in a fixture. The model (`UsageSnapshot`, `ProviderUsage`, `UsageWindow`, `UsagePace`) has no field for it, and the runner's privacy check fails if a personal value reaches the model.
- Pace is decoded from numeric fields only. CodexBar's English `summary` and `stage` text is never read, so the UI cannot depend on wording.
- The format was observed with CodexBar 0.84.0 and is not a contract. `UsageParser` is tolerant: unknown keys and providers are ignored, one bad element never hides the others, a field it cannot read becomes nil, and nothing is guessed.
- `UsageThrottle` holds the refresh rules (no overlap, 300 s between automatic refreshes, a manual request allowed after 30 s). It takes the time as a parameter, so it has no clock of its own.

## App-level models, menu bar and usage

- `AgenticMain` (App) creates `ReposModel`, `NotesModel` and `UsageModel` once and passes the same instances to the scenes that use them: the notes to the main window (`ContentView`), the repos to the menu bar panel (`MenuBarPanel`) and the Settings window, the usage to the panel. `NotesModel` is given a way to read the repo list, not a copy, so a change in Settings reaches the sidebar. Views never create models.
- The models live at app level, not in a window, because the menu bar item and the usage polling must run with no window open. A view's `onReceive` or `onAppear` stops with its window, so app-level work does not use them.
- `AppLifecycle` (App) runs the two note hooks: flush the pending save when the app resigns active, and save and discard a blank note the app created when it terminates. `ContentView` keeps only the repos watch (start on appear and on becoming active, stop on resigning active). `AgenticAppDelegate` returns false from "terminate after the last window closed", so closing the main window does not quit the app.
- Usage polling is not tied to activation. `UsageModel` refreshes at launch and then every 5 minutes for as long as the app runs, whether or not it is active. The reason: a menu bar app is rarely active, so a timer that paused while inactive would leave the attention symbol stale. The timer is a task in the model; it is cancelled when the model is deallocated.
- The app has two icons, both drawn once as SVG in `Resources/Icons`. `AppIcon.svg` (a full-color squircle) is rendered to `Resources/AppIcon.icns` by `scripts/make-app-icon.sh`, and the `.icns` is committed: the build copies it and renders nothing, because no SVG renderer is installed on a clean machine. `MenuBarIcon.svg` is the same glyph in black on a transparent background; the build copies it into the bundle and `MenuBarIcon` loads it as a template `NSImage`, so the system tints it for light, dark and highlighted menu bars. The glyph is tinted with the warning color while `needsAttention` is true; this replaces a warning symbol, so the logo is always the menu bar item. Without the file in the bundle (a build that skipped `build-app.sh`) the label falls back to an SF Symbol.
- `UsageModel` (App, main actor, `@Observable`) holds the last good snapshot, the last failure, the throttle and the refresh and timer tasks. Views (`UsageSection` in the panel, `UsageDetailView`) render it and send intents ("refresh"); they never run processes. The menu bar label reads `UsageSnapshot.needsAttention` from Core.
- The only process is the CodexBar command, run off the main actor through `CodexBarUsage` with the executable from `CodexBarLocator.find()`. Every path (launch, the timer, opening the panel, the button) asks `UsageThrottle` first, so no two fetches overlap.
- Numbers become words in App only: `UsageFormat` (Core) gives whole percentages, the bar range, the duration text and the reset form (`ResetForm`: now, same day or another day), and `Strings` writes the sentences. The absolute reset time is formatted in App, in the user's locale. Failure words come from one mapping, `UsageMessages`.
- The reset wording exists once, in `UsageWindowDetails` (App), used by the expanded rows and by the popover's extra windows.


- `ReposModel` (App, main actor) holds the repo list, the launch-in-progress flag and two messages: the launch error and the error of a list action (add, remove, folder pick). Views send intents to it; they never touch the list file, processes or AppleScript. `openClaude(_:)` is the one launch flow, used only by the menu bar panel; the list is edited only in the Settings window (`RepositoriesSettingsTab`, which receives the model through the environment), and the main window knows nothing of repos.
- The menu bar panel closes before it acts. `MenuPanelWindow` (App) holds the panel's own `NSWindow`, captured by a background view (`MenuPanelWindowCapture`) when the panel's content joins its window, and `close()` calls `orderOut(nil)` on that window. The key window is not used, because another window may be key. This is the one type that touches the panel's window. The approach was chosen over closing or re-creating the window so the menu bar item keeps opening the panel; whether it does so on the next click is verified by hand only. The content of a menu bar item is kept alive between openings, so its view state would be remembered; `MenuBarPanel` changes an `id` on the usage rows each time its own window hides (it loses key status or stops being visible), which drops that state and makes the panel open collapsed.
- A launch error is shown by `PanelLaunchAlert` (App), which watches `ReposModel.launchError` with `withObservationTracking` and presents an `NSAlert`. It is created once, at app level, so it works with no window open. When the alert is dismissed the message is cleared, so the same error twice in a row is seen as a change and shows again. The errors of the list actions are a different message (`listActionError`), shown as an alert in the Settings window.
- The list changes only through `RepoStore`. Errors reach the user through one mapping, `RepoMessages`.
- The tmux calls run off the main actor, through `TmuxLauncher` only. The AppleScript runs on the main actor, through `AppleScriptRunner`, the one App type that runs AppleScript (`run` for scripts with no result, `evaluate` for the text they return). The script itself is `ITermAttach.script`, text from Core.

## Styles

- The menu bar panel and the in-app windows are one design, so the style is defined once, in the `DesignSystem*.swift` files of the App target. `DesignSystem.swift` holds the constants (the spacing scale `DesignSystem.Space`, the sizes and radii); `DesignSystemText.swift` holds the text roles; `DesignSystemStyles.swift` holds the modifiers for a color, a tint or a background that carries a meaning.
- A text role (`TextRole`) bundles a font and a color and is applied with `.textRole(_:)`. The same kind of text has the same role in the panel and in the windows. A new kind of text is a new role there, not a font written in a view.
- Views never name a font, a color, an opacity, or a number for padding, spacing, a frame or a radius. They apply a role, a modifier or a `DesignSystem` constant. A new spacing value is a step or a constant added to `DesignSystem.swift`.
- `scripts/check-style.sh` enforces it by scanning `Sources/AgenticApp` outside the `DesignSystem*.swift` files, which are the only place a style may be written; its rules and the way it reads comments and strings are in its docstring. Each error names the file and line and the role or constant to use. It is a ratchet: `scripts/style-baseline.json` pins the violations per file, a file can only go down, a new violation fails, and a pin above the real count fails until it is lowered (`scripts/check-style.sh --update`). The pin is never raised and there is no exception list. The check runs its own fixtures first (`scripts/style-fixtures`), so it cannot pass without being able to fail.
- The text roles have no part in Core: a role is a SwiftUI font and color, and the runner imports only Core.
- Known limits of the check, see [verification](/docs/technical/verification.md): it reads source text, so it does not see a style set by a system control (`.controlSize`, `.buttonStyle`), and it does not verify how the app really looks.

## Where each rule lives

- Which names are notes (`NoteRules.isRepoNoteName`) and how a new one is named (`NoteScheme`): Core, defined once; listing, creating and the blank-note cleanup all use them. The title of a repo note is its name; the first-line title rule (`NoteRules.title(of:)`) serves only the default scheme.
- Which repo a new note goes to when none is named (`RepoNotesLibrary.repoIDForNewNote`): Core, one function. Cmd+N, its menu item and their disabled state use it.
- Blank-note removal (`NotesFolder.discardIfBlank`): Core. The model decides when to call it and for which notes (see below).
- Image-paste decision (`ImagePaste.source(of:)`): App, one function. The paste hook in `NotesModel.markdownForPastedImage` only saves through the `NotesFolder` of the open note's repo.
- Formatting menu (`NotesCommands`) and its notification names (`FormatRequest`): defined once. The editor's bus, image provider and paste hook are set in `NoteEditorView` only.
- Image rendering (`NoteImageProvider`): resolves references through `NotesFolder.imageURL(forReference:)` in the open note's repo; its fingerprint is the repo's root path plus `NotesFolder.assetNames()`, so a new image shows at once, and a switch to a note of another repo swaps the provider: the engine keeps the old provider unless the fingerprint changes.
- Blank-note timing (`NotesModel`): when the selection moves away, when another note is created, and on quit (after the final save), only for a note this session created. The note in the editor is never discarded.
- Outside-change decision (`NoteSync.decide`): Core, pure, compares texts only. `NotesModel` applies its result (reload, conflict banner, missing note) and holds the conflict state; the banner is in `NoteDetailView`. Every path that leaves the open note goes through `NotesModel.leaveOpenNote`.

## Paste rule and its reason

The engine calls the paste hook for every paste. The hook takes over only two cases: a pasteboard with an image file URL (saved by import, keeping the original file), and a pasteboard with image data and no text or rich-text flavor (a screenshot, saved as PNG). Everything else returns nil, so web pages and Notion keep the engine's text and rich-text paste. An image copied from a web page usually also carries HTML, so it pastes as text. This is deliberate: an image that comes with text is not guessed to be a picture.

## Dependencies

- The Markdown engine (`swift-markdown-engine`) is pinned by revision in `Package.swift` and `Package.resolved`. Moving it means changing both files in the same change, and the pin stays a revision, not a version range or branch, so a build is reproducible.
- Core has no dependencies. Keeping it that way is what lets the runner build without the engine.
