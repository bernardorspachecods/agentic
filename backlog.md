---
bkf: document
description: "Open work that is not scheduled yet, one `###` entry per item, each shown as a To-do card on the board."
tags: [backlog]
---

# Backlog

Remove an entry when it is closed; do not keep history.

## Format

Each open item is one `###` entry. The heading is a short imperative or descriptive
sentence. The body has two parts:

- **Result:** what exists when the item is done.
- **Reason:** why the item matters, plus any detail it needs (files, links, open
  questions).

The Agentic app's board shows each `###` as one To-do card, and the heading is the
card's title. The body becomes the prompt of the agent that works on the item, so each
entry must stand alone: say what to do and why, without relying on the other entries.

## Not a priority yet

### Bring back a Working column of tmux windows

**Result:** The board has a second column, Working, with one card per live tmux window (Show Window, Close Window with confirmation, a pane preview), Keep Awake counts those windows, and the unused `bkf` task and merge-queue code is deleted from the app.

**Reason:** `bkf` dropped its task store, so the board was cut to To-do only on 2026-12-02 and the task code was left in place, unused. The plan, with draft briefs to revise first, is in `~/.plan-runs-pending/agentic/board-working-column/`.

### Hide a started backlog entry from To-do

**Result:** A backlog entry that was started from the board leaves To-do while its session runs, with no store kept by the app.

**Reason:** Today a started entry stays in To-do next to its running session. The rule considered (match the tmux window name to the heading), its limits and an alternative are in `~/.plan-runs-pending/agentic/hide-started-todo/plan.md`.

### Extend voice notes: configurable shortcuts, a pending queue and languages

**Result:** The voice note feature (see [voice-notes.md](/docs/behavior/voice-notes.md)) also has: shortcuts the owner can change in Settings, Shortcuts, with the conflict check that other shortcuts use; a pending queue, so a capture that is open in the preview survives a quit or a crash; and recognition in languages other than Portuguese (Portugal), with the model's prompt in each language; and, if the owner wants it, capture from the iPhone through the iOS app below.

**Reason:** Today the voice note shortcut is fixed and not in Settings, a capture open in the preview is lost on quit or crash, and only pt-PT is recognized. Each of these is a gap the owner has to work around. The shortcuts belong in the same Settings tab as every other shortcut, and the languages need only the rules the feature already has. An iPhone capture would reuse the same filing rules through the iOS app, so it waits for that app.

### Use Agentic from the iPhone through a native iOS app

**Result:** A native iOS app, for the owner only, that talks to a server on the Mac
and works the same way as the Mac app: an overview of every session per repository
with its state (working, waiting for input, and the other attention labels `bkf`
gives), the notes (read and write), and launching sessions and board actions.

**Reason:** The Claude mobile app can reply to sessions through Remote Control, but it
has no overview of which sessions are waiting for the owner and which are working.
The Agentic board already has that state. Replying inside a session stays outside this
app: Remote Control in the Claude app, or SSH plus `tmux attach` from a phone terminal
app over Tailscale.

Decisions already made (2026-11-20):

- Native iOS in SwiftUI, not a web page: the server and the app share the same
  `Codable` types, and the design-system tokens carry over. The views are new, since an
  iPhone fits lists and a `NavigationStack`, not board columns or a sidebar.
- A separate headless executable on the Mac (`agentic-server`) that depends only on
  Core, so it keeps running when the app window is closed. It listens on localhost
  only and is reached through `tailscale serve` (HTTPS, the owner's tailnet only), so
  the app builds no authentication of its own.
- A free Apple ID (Personal Team) to start: the installed app expires after 7 days and
  push notifications are not available. Paying for the Apple Developer Program is
  decided when step 5 is reached, or earlier if reinstalling becomes a burden.
- Way of working: Haiku 5.5 implements, Claude reviews.

Steps, each one adds to the previous without rewriting it:

0. Split Core: a model module with the types and pure rules, built for macOS and iOS,
   and the Mac-only part (`bkf`, tmux, file stores) that depends on it. `Process`
   does not exist on iOS, and `BkfClient`, `Tmux*`, `RepoStore`, `NotesFolder` and
   others use it or the Mac file system. `DesignSystem.swift` imports AppKit for one
   `NSColor`.
1. `agentic-server` plus a read-only iOS app: sessions per repository with their state.
2. Notes: read and write.
3. Actions: launch sessions and the board actions, through `bkf launch` and `bkf task`.
4. Jump into a session: a Remote Control link if `bkf` or Claude exposes one (unknown),
   otherwise the `tmux attach` command for an SSH app.
5. Push notifications when a task starts waiting for input.

Open questions and risks:

- How much board coordination (polling, actions) still lives in `BoardModel` in the
  App target and must move to Core before step 1 is unknown.
- What happens when the same note is edited on the phone and on the Mac at once must be
  checked against the current "Changes made outside the app" rule in
  [notes.md](/docs/behavior/notes.md), not assumed.
- An iOS app needs an Xcode project or a generator such as XcodeGen; `scripts/check.sh`
  covers macOS only, so shared logic stays checked by the runner on the Mac.
- The HTTP server is either a minimal one on `Network.framework` or a dependency such as
  Hummingbird; the repository has one dependency today.
- Start only after the board work in progress at the time of writing is committed,
  since step 0 touches the same Core files (`BoardColumns`, `BoardCounts` and others).
