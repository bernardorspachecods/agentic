---
bkf: document
description: "The Daily document in the Notes sidebar: one daily.md at the root of the agentic repository, the repository rule, the sidebar row and its selection, the empty and unreadable states, saving, outside changes and the conflict banner, images, the memory, and the known gaps."
tags: [behavior, daily, saving]
---

# Daily

Daily is one Markdown file, `daily.md`, at the root of the agentic repository. It is a section of its own at the top of the Notes sidebar, headed "Daily", with one row that names the file. Selecting the row shows the file in the notes window's detail column, in an editor of the same kind as the note editor. The notes rules in [notes.md](/docs/behavior/notes.md) apply to the editor and the image paste, and a selection in Daily can be added to the board the same way, see [Adding the selection to the board](/docs/behavior/notes.md#adding-the-selection-to-the-board); the board is in [board.md](/docs/behavior/board.md).

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Which file the section edits and which repository it needs | [The file and the repository](#the-file-and-the-repository) |
| How the Daily row is shown, selected and left | [The sidebar row and its selection](#the-sidebar-row-and-its-selection) |
| What the section shows when there is no file or it cannot be read | [Empty and unreadable states](#empty-and-unreadable-states) |
| When text is saved | [Saving](#saving) |
| How a change made outside the app appears | [Changes made outside the app](#changes-made-outside-the-app) |
| How images are pasted | [Images](#images) |
| Whether the selection is remembered across launches | [Memory](#memory) |
| Known gaps | [Known gaps](#known-gaps) |

## The file and the repository

- The file is `daily.md` in the root of the repository whose folder is named `agentic` (compared ignoring case). The first such repository in the Settings list is used; a folder named `agentic-tools` or a folder nested under another repo does not count. The file is in `.gitignore` (`/daily.md`), so it is never committed by the app.
- The section never edits any other file. It does not read or change the notes of the repository, and it does not use the notes' folder except to save pasted images there.
- The section has no search field and no list of items. Its toolbar "+" is the notes' "+", which creates a note.

## The sidebar row and its selection

- The Daily section is the first section of the Notes sidebar, above the repositories. It is shown only while the repository named "agentic" is in the list and its folder exists. It is hidden while a search is not blank, because search covers notes only.
- Selecting the row first saves the open note, as selecting a note does, then clears the note selection and shows the file in the detail column. The editor is the same as the note editor, with the same conflict banner.
- Selecting a note, creating a note (Cmd+N, or Create on the Note choice of the New To-do form that the "+" opens) or starting a search leaves Daily: its pending text is saved first. When that save fails, the switch does not happen, an alert shows and the text stays in the editor. A search that starts hides the row, and the notes are shown.
- The Notes commands act on Daily as follows. Format (Bold, Heading 1-3) and New To-do from Selection act on the Daily editor while Daily is shown; Delete Note is disabled while Daily is shown. A to-do started from a Daily selection takes that text out of `daily.md` once its launch succeeded, when the sheet's removal toggle is on, under the same rules as a note ([adding the selection to the board](/docs/behavior/notes.md#adding-the-selection-to-the-board)).
- Leaving the Notes section for the Board saves Daily's pending text. The choice of Daily is kept: returning to Notes shows Daily again.

## Empty and unreadable states

- No repository named "agentic" in the list, or its folder is gone: the Daily section is hidden, and a Daily that was shown leaves the detail column. Nothing is written.
- A missing `daily.md` in an available repository is an empty document. Nothing is created until the owner types; the first edit creates the file.
- A `daily.md` that exists but is not UTF-8 text shows the line "daily.md could not be read as text." and the editor is not shown. Nothing is ever written over that file. When the file is changed again and reads as text, the section shows it as an outside change.

## Saving

- The text is written 0.5 s after the last edit, and at once when Daily is left (a note is selected, a note is created, a search starts or the Board is shown), when the app resigns active, and when the app quits. This is the same rule as the notes.
- The text is written atomically: a reader never sees half of it.
- Nothing is written until the owner types. Showing the section, or an outside change that the section shows, never writes the file. A text equal to the text last read or written is not written again.
- A failed write shows the alert "Could not save daily.md. The text stays in the editor."; the text stays in the editor and the next save tries again.

## Changes made outside the app

Another program, typically an agent or an editor, can change `daily.md` while the app is open. While Daily is shown and the app is active, the file's modification date is checked once per second, and the file is read only when that date changed. The comparison is by text, through the rule in Core (`NoteSync`), the same rule the notes use:

- Unchanged: nothing happens. A change the app just saved is never treated as an outside change.
- The file changed and the editor has no unsaved text: the editor shows the file's text.
- The file changed to exactly what the editor holds: nothing is shown.
- The file changed and the editor has unsaved text: autosave pauses and a banner appears above the editor, "This note was changed outside the app." with two buttons:
  - "Keep my version" writes the editor text over the file and resumes autosave.
  - "Use the disk version" loads the file's text into the editor and resumes autosave. The editor's unsaved text is discarded; the Daily file holds one text, so there is no copy as a note as in the notes section.
- The file is gone (deleted or renamed outside): the editor keeps its text, and autosave resumes. The next edit writes the file again, which recreates it.

The watch runs only while Daily is shown and the app is active. It stops when Daily is hidden and when the app resigns active, and starts again when the app becomes active and Daily is shown.

## Images

- An image pasted into the editor is saved in the agentic repository's images folder, `.notes-assets/`, which is the same folder the notes of that repository use, and the Markdown `![](.notes-assets/<name>)` is inserted. The rules of image paste are in [notes.md](/docs/behavior/notes.md#images).
- A paste of text pastes as usual. If the image cannot be saved, the alert "Could not save the image." shows and nothing is inserted.

## Memory

- Daily has no shortcut of its own. The View menu's section items and the Shortcuts tab's View group list only Notes (Cmd+1) and Board (Cmd+2) among the section commands; Daily is not a repository, so Expand All and Collapse All Repositories do not change it.
- The selection of Daily is not remembered across launches: the notes section opens with no note and no Daily shown, as before. The section choice (Notes or Board) is remembered.

## Known gaps

- The rules of this section are not in the runner: its model is in the app target, which the runner does not import. The decision it applies on an outside change, `NoteSync`, is checked by the runner; the save gating, the poll, the banner and the empty states are verified by hand (see [verification](/docs/technical/verification.md)).
- "Use the disk version" discards the editor's unsaved text, unlike the notes, which keep it as a new note. Daily has one file and no second place to keep it.
- Changes are seen only while the app is active and Daily is shown. A change made while the app is in the background shows when the app becomes active again.
- A file changed outside within the same modification time as the app's own save (the file system keeps one date for both) can be missed until its next change.
- A search that starts while Daily is shown hides Daily; clearing the search does not bring Daily back.
