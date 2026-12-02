---
bkf: document
description: "What voice notes do: the spoken and typed capture from one global shortcut, the preview, the owner's corrections, the save into a repository's notes file or the Daily file, how the local model is chosen and what it is told, what happens with no model, permissions, and the known gaps."
tags: [behavior, notes, voice, model]
---

# Voice notes

A voice note turns one spoken or typed idea into one Markdown line in a file of a repository: one of its notes files, a new one, or the Daily file. A local model proposes the repository, the file, the section and the line; the owner sees the proposal in a floating panel, can change it or correct it, and saves it. Nothing is written before Save. A save only adds one line (with the section or file it needs) to the file it names, and never edits the rest of the file. The notes files that the notes window shows are described in [notes.md](/docs/behavior/notes.md), and the Daily file in [daily.md](/docs/behavior/daily.md).

The code that runs this is listed in [technical architecture](/docs/technical/architecture.md#voice-notes).

## Navigation map

| What you are looking for | Section |
| --- | --- |
| The shortcut, the menu row and the buttons of the panel | [Starting a capture](#starting-a-capture) |
| The phases a capture goes through | [Phases](#phases) |
| Which model runs, on which machine, and when | [Choosing the model](#choosing-the-model) |
| What the model is told about each repository and file | [What the model is told](#what-the-model-is-told) |
| How the proposal's repository, file, section and line are read | [Proposal rules](#proposal-rules) |
| Which files a note can go into, the Daily, and two-level sections | [Files and sections](#files-and-sections) |
| Correcting the proposal before Save | [Corrections](#corrections) |
| What happens when no model answers | [With no model](#with-no-model) |
| What the save adds to a file | [Saving a line](#saving-a-line) |
| Which permissions it needs | [Permissions](#permissions) |
| What is not built or not tested | [Known gaps](#known-gaps) |

## Starting a capture

- Control-Option-Command-N opens a capture, and only from idle: while a capture is open (typing, filing, the preview, a correction) the press does nothing, so it never loses a capture or a draft. It is system-wide, works while another app is in front, is fixed and cannot be changed in Settings. If it cannot be registered at launch, the app shows nothing about it and the rest of the app still works; see [Known gaps](#known-gaps).
- The menu bar panel has no entry for voice notes. The global shortcut is the way to open a capture.
- The panel does not take the focus of the app in front. It takes the keyboard only when it needs it: the capture field and the preview.
- The capture field (phase typing) has the focus as soon as it opens. Return files the text; Escape cancels; blank text goes back to idle. There are no buttons in this phase.
- Tab and Shift+Tab move the focus to the next or previous control, in the capture field and the correction field alike; Option+Tab inserts a tab. While dictating, Tab does nothing, as the other keys do.
- Holding the space bar dictates into the field, in the field and in the preview's correction field alike. A short press types a space as usual. A press held for 0.3 seconds or more starts dictation at the cursor: the live transcript shows there while the key is held, and the release ends it, leaving the final text in the field. While dictating, Return and typed keys do nothing. Escape while dictating stops it and removes its text. A dictated text is then edited or filed like a typed one.
- The panel's buttons, by phase:
  - Preview: the repository picker, the file picker, the section, the line, a correction field ("Tell the model what to change…"), the transcript and what answered; Cancel (Escape) discards the draft; Save (Return, when it is enabled and the correction field does not have the focus) saves it. Return in the correction field sends the correction and never saves.
  - Revising: "Updating…" with Cancel, which keeps the draft as it was.
  - Filing: "Filing…" with no button.
  - Saved: a confirmation "Saved to <repo> › <file> › <section>" stays for 2 seconds, then the panel hides. A new capture clears it.

## Phases

1. **Typing**: the capture field. Opening the note checks the microphone and speech recognition (macOS asks once for each) and installs the Portuguese (Portugal) recognition model if needed, in the background, without starting the microphone, so a hold can start at once. A problem with them shows under the field, and the typed text stays.
2. **Filing**: the typed text, or the dictated text, is sent to the model (or the fallback is built). The panel shows "Filing…" with no button.
3. **Preview**: the proposal, which the owner may change. Nothing is written yet.
4. **Revising**: a correction is being sent to the model; see [Corrections](#corrections).
5. **Saved**: the confirmation above, then idle.

The transcript is what the recognizer heard; it is not edited before filing. A blank typed text returns to idle and files nothing. A dictation that fails, or a problem with the recognizer, shows its message under the field or in the preview, and the owner's text stays.

## Choosing the model

- The app asks through the `homelab` command, the owner's common command for local models: it owns the machines' addresses, the probes and the timeouts of both, so they change without a change here. What the app may rely on is its contract, `cli/contract.md` in the homelab repository, and nothing else of it.
- The machines, the models and the limit of the answer are in `homelab.toml` at the root of this repository, and the build copies it into the app. The app names the entry, never a machine or a model. It is at the root so `homelab check --live`, run in the repository, checks what the app ships.
- The request asks for one structured answer, with thinking at the `low` level, a 4096-token context and temperature 0. It goes on standard input, never in the arguments, where any process of the Mac could read what the owner said.
- Why devlab first: the Mac's memory and GPU are used only when there is no other choice, because a model on the Mac slows the agents and tests the owner runs there.
- The fallback is asked when devlab does not answer or lacks the model, and it is a different, weaker model: the Mac has only `qwen3:8b`. The owner decided this, over the same model on both machines, and accepts that the answer depends on where it ran, because the preview is always shown before anything is saved. The preview therefore names the machine that answered, and the model too when the fallback answered.
- Why `gpt-oss:20b`: chosen on 2026-11-29 from a test of seven tasks on devlab's RTX 5060 (8 GB of VRAM), one run each. It gave the best summary, normalized JSON (ISO date, numeric total) and the closest Portuguese from Portugal at about 45 tokens/s (13 GB, 85% on the GPU). It answered one Portuguese prompt in English and still wrote "Você" and "na ecrã". `qwen3:8b` ran at about 80 tokens/s and was right on classification, but wrote Brazilian forms ("rodar o arquivo na tela") and changed a fact in its summary. `qwen3:14b` ran at about 14 tokens/s (42% on the CPU) and was no better than the 8B. Filing is classification and needs no thinking, but `gpt-oss` cannot turn thinking off, only set it to `low`, which the request does.
- A request that was sent and failed is not sent again, neither to the same machine nor to the fallback: the model may have run, and the owner can file by hand at once.
- Cancelling a capture or a correction, or quitting the app, interrupts the command, so no request outlives the panel.

## What the model is told

- Only the repositories whose folder exists in the Settings list (see [repos](/docs/behavior/repos.md)) are offered to the model.
- For each one: its name, a description, and for each of its notes files the section headings in file order. The agentic repository also lists the Daily file, `daily.md`, with its headings. The model may answer any repository with the file "daily"; the Daily is always written in the agentic repository's `daily.md` (see [files and sections](#files-and-sections)). The description is the first paragraph of its `README.md` that is not a heading, badge, image or blank line, with Markdown links reduced to their text and cut at 300 characters. Else the `description:` of the front matter of its `MAP.md`. Else the repository's name. The description is what makes the filing work: in the 2026-11-29 test on the owner's real notes, the same prompt filed 3 of 7 ideas in the right repository with names and sections only, and 7 of 7 with the descriptions and the two examples the prompt now carries.
- Headings are the lines that start with one to six `#` and a space, not inside a fenced code block. The model never sees the content of the notes, any other file, or any other repository's notes.
- The owner's words about the place win: a repository, a file ("num ficheiro novo", "in notes2"), the Daily ("no daily", "dia"), a section ("na secção X") and a new section ("numa secção nova chamada Y"). The model picks the Daily only when the owner mentions it.
- In the prompt test of 2026-11-29 on devlab, 13 of 13 were right: 10 filings (owner instructions, the Daily, a new file and a new section among them) and 3 corrections. Each took 2 to 6 s.
- The prompt asks for the repository, the file, an existing section where one fits (otherwise a short new one, flagged as new), and the idea as one Markdown line. A to-do is `- [ ] ` and anything else `- `. It asks the model to keep the owner's meaning and details, to add nothing, and to write in the language the owner spoke. For Portuguese it asks for Portugal's forms and not Brazilian ones. The model's answer is checked by the rules below, and the preview is the guard against the rest.

## Proposal rules

- The repository is the one whose name matches the model's answer ignoring case. "inbox", or a name that matches no repository, gives no repository: the preview has no repository chosen and Save is off until the owner picks one.
- The section is an existing section when the model's name matches one ignoring case, with `#` and surrounding spaces removed; the existing spelling is kept, and the section is not new. Otherwise the model's name is the section, flagged as new. A repository with no sections always gets `To do`, flagged as new, and so does an empty section name.
- The line is the model's text with newlines turned into spaces and a leading `- ` added when missing. A line with no text after its dash is refused, and the preview falls back as described below.
- The file is the one the model names when it is one of the repository's notes files; "new" is a new notes file; anything else is `notes`. "daily" is the Daily file whatever repository was chosen, and the section is then read from `daily.md`, of the agentic repository.
- The preview recalculates "new" when the owner changes the repository or the section.
- The owner changes the repository and the file in the preview's pickers. The file picker lists the repository's notes files, then Daily (when the agentic repository exists), then "New file". Choosing Daily needs no repository.

## Files and sections

- The files offered are each `notes.md`, `notes2.md` and so on that the repository has, a new notes file, and the Daily file `daily.md` at the root of the agentic repository, only there. The Daily is never written in another repository.
- A section is a heading, and a two-level section is written `Parent > Child`. The child is looked for only inside its parent, so a child of the same name under another parent is a different section. Each part is compared ignoring case, as in the proposal rules.
- A missing child under an existing parent is added at the end of the parent's body, after one blank line, as a heading one level below the parent.
- A missing parent is added with its child and the line. In `daily.md` the new day goes at the top, as `## <day>` with `### <repo>` under it, so the newest day stays first. Elsewhere it is added at the end of the file.
- A new notes file takes the first free name in the order `notes`, `notes2`, `notes3` and gets only the section and the line.

## Corrections

- A correction is written or spoken into the preview's correction field: holding the space bar dictates into it, as in the capture field, and Return sends the text. A spoken correction is sent only when the owner presses Return after the release. A blank correction does nothing.
- The model is sent the current draft (repository, file, section, new section, line) and the correction, and answers the whole proposal again. The prompt asks it to change only what the correction asks. The transcript is kept, and nothing is saved.
- The answer replaces the draft and what answered is shown. A correction can change the repository, the file, the section or the line.
- A failed correction keeps the draft as it was and shows why in the preview, with a message for each cause in [With no model](#with-no-model). The owner can try again or edit the draft.

## With no model

- When no model files the note, the proposal is the inbox, the section `To do` and the transcript as one line `- <transcript>`, and the preview shows why. The causes are told apart because the owner does something different about each: the `homelab` command is not installed, it refused the request (a bug in the app or in `homelab.toml`, shown with the command's own reason), no machine answered, the machine asked last lacks its model, the request was sent and gave no usable answer, or the model's answer could not be read as a filing.
- A message names no machine: the command's exit code does not say which one failed, and the wording of its errors is not part of its contract.
- Either way, nothing spoken or typed is lost while the preview is open: the owner chooses the repository, edits the section and line, and saves. Cancel is the only way to discard it.

## Saving a line

- Save is enabled only when a repository is chosen whose folder exists, or the file is Daily, and the line has text after its dash. It writes the one file of the draft and nothing else. A Daily save writes `daily.md` at the agentic repository's root, whatever repository was chosen.
- Before writing, any text pending in the notes window's open note and in Daily is saved. If that cannot be done, the voice note is not filed, the draft stays in the preview and the message says so.
- A new notes file is created with the first free name, and gets only the section and the line.
- The line is appended after the last non-blank line of the section. A section is a heading of the same text (ignoring case) and the lines up to the next heading of the same or a higher level; a heading inside a code fence is not a heading. The rest of the file is kept byte for byte.
- A section that does not exist is added at the end of the file as `### <section>` with the line under it, after one blank line.
- A missing `notes.md` is created with the section and the line. The file is read again just before the write, so an edit made meanwhile is kept.
- A save that fails leaves the draft in the preview with the message, and the owner can try again.

## Permissions

- Each capture checks the microphone and speech recognition; macOS asks the owner once for each. The usage texts are in `Resources/Agentic-Info.plist`. A denial shows the matching message in the panel and does not change any file.
- Recognition is on-device, in Portuguese (Portugal) only. Its recognition model is downloaded on the first use, and a download failure shows its message.
- The global shortcuts use Carbon's system-wide hotkey registration, which needs no Accessibility permission.
- The microphone and speech permissions last across rebuilds only when the app is signed with a stable certificate (the build uses the Mac's "Apple Development" certificate when there is one). Signed ad-hoc, macOS asks again after each rebuild, as [repos.md](/docs/behavior/repos.md) notes for Automation.

## Known gaps

- The shortcut is fixed and is not in Settings.
- If the shortcut cannot be registered at launch, nothing in the app says so: the panel no longer shows a "Shortcut unavailable" note, and the shortcut does nothing until the app is relaunched.
- The model may file a note into the Daily or a new notes file when the owner did not ask for it; the preview is where the owner catches it. Nothing else checks the file.
- A correction is applied by the model and is not checked against the owner's words; the owner sees the result in the preview and corrects it again or saves it.
- There is no pending queue. A capture open in the preview, or a recording, is kept only in memory: quitting or a crash loses it, and Cancel discards the draft.
- Only Portuguese (Portugal) recognition is set up. Other languages are not offered.
- The model sometimes writes Brazilian Portuguese or English; the preview is where the owner catches it. Nothing else checks the line.
- Escape cancels only while the panel has the keyboard: the capture field and the preview. While the owner dictates, Escape stops the dictation and drops its text, and does not cancel the capture.
- Losing the panel's key status or the field's focus ends a dictation, and its text stays in the field; the release may then never reach the field.
- A capture cannot be cancelled while it is being filed; it finishes in the preview.
- The fallback model is weaker in Portuguese and at following the filing rules, as [Choosing the model](#choosing-the-model) says; the preview is the only guard.
- No check runs a microphone, real key presses, the hold and release of the space bar, the speech recognizer, the global shortcut, the panel, or a live model. Those are verified by hand only, see [verification](/docs/technical/verification.md#known-gaps); the look of the panel is checked by eye on the renders named there. The checks cover the rules that the filing and the save apply, with a fake command and temporary folders.
