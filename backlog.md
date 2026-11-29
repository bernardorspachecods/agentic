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

### Capture a note by voice and file it in the right repository's notes

**Result:** From a global shortcut (and a button in the menu bar panel), the owner
speaks an idea; Agentic transcribes it, a local model (devlab, or the Mac when devlab
is off) picks the repository and the
`###` section of its notes file and condenses the idea into one line (usually a
`- [ ]` to-do), a preview shows "repo › section: line" for the owner to confirm, edit
or cancel, and on confirm the line is appended to that notes file.

**Reason:** The owner's notes are short to-do lists in each repository's `notes.md`
(see `~/desmor-hub/notes.md`), and ideas come up away from the keyboard. Choosing a repo
and a section among a few is classification, which a small local model does well; the
value is capturing fast without opening a Claude session, at no cost. The preview
shows where the model ran (devlab or Mac).

Decisions so far (2026-11-29, the owner may change them):

- The model runs on devlab when devlab answers, and on the Mac's own Ollama
  (`http://localhost:11434`) when it does not, so the Mac's memory and GPU are used
  only when there is no other choice: a model on the Mac slows the agents and tests the
  owner runs there. Decide per capture with a short check (`/api/version`, about 1 s
  timeout) on devlab first. On the Mac, pass a short `keep_alive` so the model unloads
  soon after the capture instead of staying in memory for Ollama's default 5 minutes.
- devlab's Ollama is at `http://100.114.139.82:11434` over Tailscale; the `~/homelab`
  repository owns devlab and its checks. Model `gpt-oss:20b`, chosen from a test of
  seven tasks on 2026-11-29 (one run each, on devlab's RTX 5060 with 8 GB of VRAM):
  - `gpt-oss:20b` (mixture of experts, 13 GB, 85% on the GPU): ~45 tokens/s, the best
    summary, normalized JSON (ISO date, numeric total), the reasoning task right, the
    closest to Portuguese from Portugal ("apanhar o autocarro", "ficheiro", "ecrã"),
    but it answered one Portuguese prompt in English and still wrote "Você" and
    "na ecrã".
  - `qwen3:8b`: ~80 tokens/s, right on classification, simple code and the bash bug,
    but Brazilian forms ("rodar o arquivo na tela") and a fact changed in the summary.
  - `qwen3:14b`: ~14 tokens/s (42% on the CPU), no better than the 8B.
  - With thinking off, both Qwen3 models got a simple arithmetic task right about half
    the time (5 runs each); with thinking on, always. Filing a note is classification
    and needs no thinking; `gpt-oss` cannot turn thinking off, only set it to `low`.
- Call `/api/generate` with `"think": "low"`, a JSON schema in `format`
  (`{repo, section, line}`), an explicit `num_ctx`, and a prompt that names the
  language to write in. The Mac's Ollama (Homebrew) has no model pulled yet; use the
  same model on both so results do not depend on where it ran (13 GB fits the Mac's
  48 GB, loaded only for the capture). While loaded on devlab it holds 7.8 of the
  GPU's 8 GB.
- When neither answers (the Mac's Ollama not running), the capture is kept as pending
  (transcript and time) and filed when a model answers again; nothing spoken is lost.
- Transcription on the Mac with Apple's on-device speech recognition (Portuguese from
  Portugal and English), which is light and needs no install. Whisper on devlab's GPU
  is the fallback if its quality is poor.
- The model only chooses and condenses; it keeps the language the owner spoke and
  writes Portuguese from Portugal, not Brazil (every model tested slips into Brazilian
  forms or into English, so the prompt must say so and the preview catches the rest).
- Append only, never rewrite existing lines: `notes.md` is git-ignored, so it has no
  history. A section that does not exist is created at the end of the file.

Open questions and risks:

- Today's shortcuts are menu shortcuts that work only with the app in front; a global
  one is new (for example `RegisterEventHotKey`, which needs no Accessibility
  permission).
- Microphone and speech recognition need usage descriptions in
  `Resources/Agentic-Info.plist`, and the permission prompts may behave differently with
  the default ad-hoc signing; check it in the real app.
- Repositories with several notes files (`notes2.md`, ...): which file the model may
  choose.
- The model test above had no task like filing a note; how well `gpt-oss:20b` picks the
  repository and section and condenses a spoken idea is measured only once this is
  built.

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
