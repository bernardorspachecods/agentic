---
bkf: document
description: "Technical architecture of the Swift code: the boundary between the Core and App targets, who coordinates state, and where notes live."
tags: [architecture, swift]
---

# Technical architecture

The repository map is [MAP.md](/MAP.md). This document holds the rules that span the targets.

## Core and App boundary

- Logic that needs no UI framework belongs in `Sources/AgenticCore/`. It must not import SwiftUI or AppKit, so the runner can exercise it without a window.
- `Sources/AgenticApp/` is the macOS SwiftUI layer. It holds the app entry point, windows, and views, and it is the only target that depends on the Markdown engine.
- `Sources/AgenticFoundationRunner/` runs the Core checks as a process. It is the place for logic checks, because the local toolchain has no `Testing` module.

## Coordination

- Views send intents to a model and render the state it publishes. Views do not scan folders, read or write files, or change stored state directly.
- The model that coordinates the app lives in the App target and runs on the main actor. Logic that can be expressed without UI goes to Core and returns values, which the model applies to its state.
- Saving rule: the editor's text is written after a 0.5 s pause in typing, and immediately before the selection changes, a note is created or deleted, or the app resigns active or quits. A note whose text has not changed since it was read or last written is never written. If a write fails, the selection stays where it is so the text is not lost.
- Outside changes are polled, not watched: while the app is active the model reads the folder's stamps (`NotesFolder.stamps()`, names and modification dates) once per second. Polling was chosen over file-system events because it is simple and robust for files rewritten in place, and file-system event APIs are out of scope by decision. It reads no note content unless the open note's own stamp changed.

## Storage

- Files are the single source of truth for notes. The app keeps no separate database or copy of note content; anything it caches is derived and can be rebuilt from the files.
- The app stores no note data outside the folder the user chooses, so the notes stay readable without Agentic.
- `NotesFolder` in Core is the one type that reads and writes the notes folder. A note is one `.md` file directly in the root; its id is the file name without the extension. The default folder is `~/agentic-notes`, and no other code hardcodes a path.
- Deletion moves a note with content to the Trash (`FileManager.trashItem`) and never removes it permanently. One exception: `NotesFolder.discardIfBlank` removes a blank note (empty or whitespace only) permanently. A blank note holds nothing to keep, and blank files in the Trash would only be noise. No other code removes a note file.
- Containment: every id or image reference is resolved, symbolic links included, and must stay inside the root. An id that contains `/` or `..`, or a note or image that is a link leading outside, is refused with a typed error or `nil`. `assets/` is refused the same way when it is a link out of the root.
- Images live in `assets/` under the root and are never listed as notes. Image paths are relative (`assets/<name>`), with no spaces or uppercase, and are written as standard Markdown (`![](assets/…)`).

## Where each rule lives

- Title rule (`NoteRules.title(of:)`), blank test (`NoteRules.isBlank`): Core, defined once; the list and the blank-note cleanup both use them.
- Blank-note removal (`NotesFolder.discardIfBlank`): Core. The model decides when to call it (see below).
- Image-paste decision (`ImagePaste.source(of:)`): App, one function. The paste hook in `NotesModel.markdownForPastedImage` only saves through `NotesFolder`.
- Formatting menu (`NotesCommands`) and its notification names (`FormatRequest`): defined once. The editor's bus and image provider are set in `NoteEditorView` only.
- Image rendering (`NoteImageProvider`): resolves references through `NotesFolder.imageURL(forReference:)`; its fingerprint is `NotesFolder.assetNames()`, so a new image shows at once.
- Blank-note timing (`NotesModel`): when the selection moves away, when a note is created, and on quit (after the final save). The note in the editor is never discarded.
- Outside-change decision (`NoteSync.decide`): Core, pure, compares texts only. `NotesModel` applies its result (reload, conflict banner, missing note) and holds the conflict state; the banner is in `NoteDetailView`. Every path that leaves the open note goes through `NotesModel.leaveOpenNote`.

## Paste rule and its reason

The engine calls the paste hook for every paste. The hook takes over only two cases: a pasteboard with an image file URL (saved by import, keeping the original file), and a pasteboard with image data and no text or rich-text flavor (a screenshot, saved as PNG). Everything else returns nil, so web pages and Notion keep the engine's text and rich-text paste. An image copied from a web page usually also carries HTML, so it pastes as text. This is deliberate: an image that comes with text is not guessed to be a picture.

## Dependencies

- The Markdown engine (`swift-markdown-engine`) is pinned by revision in `Package.swift` and `Package.resolved`. Moving it means changing both files in the same change, and the pin stays a revision, not a version range or branch, so a build is reproducible.
- Core has no dependencies. Keeping it that way is what lets the runner build without the engine.
