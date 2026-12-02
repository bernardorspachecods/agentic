---
bkf: document
description: "What the notes window does: which files are notes (the notes files in each repository's root), the sidebar by repository, creating, deleting and editing notes, when text is saved, and the known gaps."
tags: [behavior, notes, saving]
---

# Notes window

The app's main window is titled "Agentic"; the title stays in the Window menu, Mission Control and accessibility, but its toolbar shows the menu bar glyph (the template icon of the menu bar item, not the app icon), with the DEV pill in a development build, in the sidebar's toolbar, centered between the window buttons and the sidebar button, instead of the title text; it hides with the sidebar. It has two sections, switched with the "Notes" and "Board" segmented control at the leading side of the detail toolbar: Notes, which is this document's subject, a sidebar and an editor, and Board, the board of tasks described in [board.md](/docs/behavior/board.md). The Notes commands (New Note, Delete note, New To-do from Selection and the Format menu) are disabled while Board is shown. The Daily document, one Markdown file at the root of the agentic repository, is a row at the top of the Notes sidebar, described in [daily.md](/docs/behavior/daily.md). Repositories are managed in [Settings](/docs/behavior/settings.md) and opened from the menu bar, see [repos](/docs/behavior/repos.md); the window shows the notes of the repositories in that list. The menu bar panel has no action for it; see [usage](/docs/behavior/usage.md) for the panel's actions.

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Which repository files appear as notes | [Which files are notes](#which-files-are-notes) |
| How repositories, notes, and search results are listed | [List and search](#list-and-search) |
| How notes are created, selected, and deleted | [Creating, selecting and deleting](#creating-selecting-and-deleting) |
| When text is saved | [Editing and saving](#editing-and-saving) |
| How changes from another program appear | [Changes made outside the app](#changes-made-outside-the-app) |
| Which formatting commands are available | [Formatting](#formatting) |
| How selected text is added to the board | [Adding the selection to the board](#adding-the-selection-to-the-board) |
| How images are pasted and displayed | [Images](#images) |
| Known gaps | [Known gaps](#known-gaps) |

## Which files are notes

- A note is a file in the root of a repository of the Settings list, named `notes.md`, `notes2.md`, `notes3.md`, and so on: `notes` followed by nothing or by a whole number of 2 or more without leading zeros, then `.md`. The name is exact and case-sensitive. `notes1.md`, `notes02.md`, `Notes.md`, any other `.md` file, a file in a subfolder, a folder and a link that leads outside the repository are never notes.
- The notes are personal: a note carries no BKF frontmatter, so BKF maps and searches leave it out. Nothing in the file marks it as private, see the known gaps.
- Notes that were in `~/agentic-notes` are not shown and nothing moves them. The app never reads, changes or deletes that folder.
- A repository whose folder is missing has no section.

## List and search

- When the Notes section is shown, its sidebar list has the keyboard focus, so the selected note shows in the accent color. With the keyboard in the sidebar, Left closes and Right opens the repository of the selected note, as its chevron does. While Daily is shown the keys change no repository, and while a search is not blank a repository cannot change.
- The sidebar lists one row per repository whose folder exists, in the alphabetical order of the repositories (see [repos](/docs/behavior/repos.md#the-list)). The row is the same as the Board sidebar's row: a folder symbol, the repository's name and, at its trailing side, the number of notes listed under it. A chevron at the row's leading side opens or closes it, and a repo row is not selectable. Expanded, it lists the repository's notes by file id, never by text from the file. Repository notes use numeric-aware order (`notes`, `notes2`, `notes10`); timestamped notes use descending id so the newest timestamp comes first. Editing a note does not change its position. A repository with no notes shows 0, no chevron and nothing under it; its name still lines up with the others. Which repositories are expanded is shared with the Board sidebar and remembered across launches; a repository seen for the first time is expanded (see [board.md](/docs/behavior/board.md)).
- The search field filters by name and text, ignoring case and accents. Every word must match, in any order. While a search is not blank, every repository with a match is expanded, its count is the number of matching notes, and a repository with no match disappears, including one with no notes. Expanding or collapsing is not possible while the search is not blank, and the View menu's Expand All and Collapse All Repositories are disabled then too (see [board](/docs/behavior/board.md#sidebar-and-search)).
- While the search is not blank and a note is open, the editor highlights the matches in that note and scrolls to the first one. The highlight is shown only; the note's text and file are not changed. Opening another note while the search is not blank highlights it too. A search of several words highlights only that exact phrase as typed, see the known gaps.
- A search that matches exactly one note opens that note in the editor, as if it had been selected. Two or more matches select nothing. Clearing the search returns the sidebar and the editor to the note that was open when the search began, or to no note when none was open or that note no longer exists. A note the owner picked by hand during the search (a click on a row, Cmd+N or the New Note sheet) stays selected when the search is cleared.
- With no repository whose folder exists the sidebar says "No repositories" and where to add them; a search with no match shows "No results".
- The first section of the sidebar is Daily, headed "Daily", with one row that names the file, `daily.md`. It is shown while the repository named "agentic" is in the list and its folder exists, and it is hidden while a search is not blank, because search covers notes only. Selecting the row shows the Daily document in the detail column, and selecting a note, Cmd+N or the "+" shows the notes again. The Daily document's rules are in [daily.md](/docs/behavior/daily.md).

## Creating, selecting and deleting

- New Note: the "+" in the toolbar, right after the "Notes | Board" control, opens the New To-do form on its Note choice; the form and its Create are described under [New To-do](/docs/behavior/board.md#actions). Create makes the note in the repository the form chooses, which is the open note's when there is one, selects it and closes the form; the panel's Note, which the same form offers, makes its note without selecting it, leaving the open note and Daily as they are, as [New To-do](/docs/behavior/board.md#actions) describes. Cancel, Escape or any other way of closing it changes nothing. Cmd+N (and the File menu item) creates the note at once in the repository of the selected note, or in the only repository whose folder exists; when there is no such repository, Cmd+N opens the form on Note instead, and it does nothing while the form is open as a sheet. While the New To-do panel is open, whatever would open the form brings that panel forward instead, with its text as it is. Both the "+" and Cmd+N are disabled while no repository's folder exists.
- A new note takes the first free name in the order `notes`, `notes2`, `notes3`, so a gap left by a deleted note is filled. A name already taken, on a case-insensitive disk even by a differently cased file, is skipped and the existing file is never overwritten. The file starts empty. It is selected and the cursor goes to the editor.
- Selecting a note opens it in the editor. With no selection the editor shows "No Note Selected" as a single quiet line of secondary text, with no large symbol.
- Delete (context menu on a row, or the menu item for the selected note; it has no keyboard shortcut) asks for confirmation ("Delete note?", naming the note and its repository), then moves the note to the Trash; Cancel changes nothing. If the deleted note was selected, the note that takes its place in the sidebar is selected, which may be in the next repository.
- The app never removes a note on its own. A new note stays on disk, empty, until it is deleted here; leaving it, creating another or quitting does not remove it.

## Editing and saving

- Text is saved automatically half a second after the last keystroke.
- Pending text is also saved before the selection changes, before a note is deleted, and when the app resigns active or quits.

## Changes made outside the app

Another program, typically an agent or an editor, can create, change or delete notes in the repositories while the app is open. The app follows the files; the files are the source of truth, and no text is lost on either side, except in the case named in the known gaps.

- While the app is active it checks the notes of every repository, and which repository folders exist, once per second. The check reads only file names and modification dates, never note content. When anything differs the sidebar refreshes, respecting the current search. A repository added, removed or changed in Settings shows at the next check. When the app becomes active again it checks at once; when it resigns active, checking stops.
- The open note is read only when its own file changed. The app compares the text it last read or wrote, the editor text and the disk text, and then:
  - Unchanged: nothing happens.
  - Disk changed, the editor has no unsaved text: the editor shows the disk text, with no banner.
  - Disk changed to exactly what the editor holds: nothing is shown; the app takes the disk text as the last read text.
  - Disk changed and the editor has unsaved text: autosave of that note pauses and a banner appears above the editor, "This note was changed outside the app.", with two buttons. "Keep my version" writes the editor text over the disk text and resumes autosave. "Use the disk version" first saves the editor text as a new note in the same repository, then shows the disk text and resumes autosave.
  - File gone (deleted or renamed outside): with no unsaved text the note is deselected silently; with unsaved text the text is saved as a new note in the same repository, which is selected. A note whose repository was removed from the list, or whose folder disappeared, counts as gone; with unsaved text see the known gaps.
- Leaving a note while a conflict is pending (selecting another note, creating or deleting a note, quitting) saves the editor text as a new note in the same repository, and the disk version stays as the other program wrote it.
- A note the app just saved is never treated as changed from outside, because the comparison is by text.

## Formatting

- Format menu: Bold (Cmd+B), Heading 1, Heading 2 and Heading 3. The headings have no default keyboard shortcut, because Cmd+1 and Cmd+2 switch the sections (View menu). They act on the note in the editor, or on the Daily document while Daily is shown, and are disabled when neither is shown. The shortcuts of these commands and of New Note and New To-do from Selection are the defaults; the owner can change or remove them in Settings, Shortcuts (see [settings.md](/docs/behavior/settings.md)). No other shortcut is added.

## Adding the selection to the board

- "New To-do from Selection" (Cmd+Shift+T, in the File menu next to "Delete note") is enabled while a note or Daily is shown. It reads the selected text of the editor and changes nothing when it opens the sheet; a started to-do may later remove the text, see below. While Daily is shown it works the same way, and it keeps the remembered To-do or Task choice.
- Right-clicking a selection in a note or in Daily shows "New To-do…" and "Start Task…" at the top of the menu, above a separator and the editor's own items. Each opens the board's "New To-do" sheet with the matching choice already chosen, To-do or Task, and the selected text as the description. With no selection the menu is unchanged. A real right-click cannot be driven in the background; see [verification](/docs/technical/verification.md#known-gaps).
- The sheet opens prefilled: the title (the first line with text, its leading Markdown markers removed: `#`, `-`, `*`, `>`, a number and a dot, `[ ]`, `[x]`, cut to the title rule; image references do not count), and the description (the whole selection). Images in the selection are made absolute against the repository's folder, so they stay valid in any repository the sheet picks and in a task's worktree. The sheet lists the images that exist as thumbnails under the description, see [board.md](/docs/behavior/board.md).
- The repository is the note's. For Daily the draft names none, so the sheet picks one as [board.md](/docs/behavior/board.md) describes under New To-do, while the images stay absolute against the agentic repository. Adding creates a to-do with the source `notes:<note file name>`, for example `notes:notes2.md`, or `daily` for Daily. Cancel changes nothing. The sheet is the one board's sheet, see [board.md](/docs/behavior/board.md).
- With no text selected, or only blank text (or text that is only images), an alert says "Select text in the note first."
- A to-do started from a selection takes its selected text out of the note, or out of Daily, once the launch succeeded, when the sheet's "Remove selected text from note" toggle is on. Only the Task choice does this, and the toggle is shown only for Task with a selection. It is on the first time and opens on the value last used, which is remembered once a to-do was created for a start with the toggle shown; To-do, Note, Cancel, a refused form and a failed creation do not change it. With the toggle off, a start leaves the note and Daily untouched and shows no message. To-do, Cancel, a refused form, a failed creation, a failed launch and starting the to-do later from its card leave the note as it is. A launch that succeeded counts as started even when its iTerm window then failed to attach. The removal takes exactly the selected text: the line breaks and markers around it stay, and the file is never deleted.
- The text is found where the selection was made, when it is still there; otherwise where it occurs exactly once in the note's current text. Matching is literal, by UTF-16 code units, so a composed "é" does not match a decomposed one. Several occurrences, or none, keep the text, and the board's alert then says the task started but the selected text could not be removed from the note. The rule is `SelectionRemoval` in Core.
- A selection is removed only from the editor's text: a selection in the search field, or a draft whose range the editor no longer holds, is never removed. An open note first takes any outside change, as a poll does. Its unsaved text is kept and written with the removal. A note in conflict is refused until the conflict banner is answered. A note that is not open is read, changed and written. A note that is gone is never created again. Daily is changed only while its editor shows the file, with no conflict, and the file exists. A failed write changes nothing.
- When the toggle is on and the owner edits the description so that it no longer contains the draft's text word for word, the text stays in the note. The sheet says so before the start, beside the start problem: "The selected text stays in the note because the description no longer contains all of it." No message follows the start. With the toggle off the sheet says nothing about the text. The rule is one Core outcome, `SelectionRemoval.outcome`: remove, kept by choice, or kept because the description changed.

## Images

- Paste: an image file copied in Finder is copied into `.notes-assets/`, a hidden folder in the root of the note's repository (its name keeps the original name, made safe, with a timestamp prefix). A screenshot (image data with no text or HTML on the clipboard) is saved as PNG in the same folder. Both insert `![](.notes-assets/<name>)`. Any other paste, including an image copied from a web page, pastes as text.
- If saving the image fails, the error "Could not save the image." appears and nothing is inserted from the image; see the known gaps for a Finder file.
- The same paste works in the board sheets (New To-do's Description and Start Task's Additional text), which save into the same folder and insert an absolute reference; see [Image thumbnails](/docs/behavior/board.md#image-thumbnails).
- Images show in the editor, including one pasted just now. The image goes to the repository of the open note.
- The images folder is never listed as a note, and an image is not removed when its note is deleted or its reference is removed.
- If a save fails, an error appears, the text stays in the editor, and the selection does not change.
- A note that was not changed is not written.

## Known gaps

- The editor's search highlight matches the trimmed query as one exact phrase, not every word in any order as the list does: a search of several words highlights only the phrase as typed, and a note with the words apart is listed but not highlighted.
- Outside changes are found by polling, about one second late. A note changed twice within one second shows only its last state.
- Reloading the open note from disk may move the cursor and resets the editor's undo history.
- There is no merge of two versions of a note and no diff; the conflict banner only chooses one of the two texts, the other is kept as a note.
- Only bold and headings are formatting commands; italic, lists, quotes, code and highlight are not available. There is no toolbar for formatting.
- When an image file copied in Finder cannot be saved, the engine may still paste the file's name as text, because a Finder copy usually carries it as text and the paste hook cannot cancel the paste. A screenshot has no text, so nothing is pasted.
- Images are never cleaned up: one stays in `.notes-assets/` after its note or its reference is gone.
- `.notes-assets/` is hidden, but git sees it unless the repository's `.gitignore` says otherwise, and the app does not change `.gitignore`.
- An image shows only in the app and in a Markdown viewer that follows relative paths that start with a dot.
- Images cannot be resized, dragged in or picked from a dialog.
- Only the notes files in a repository's root are shown; other Markdown files and subfolders are not.
- A removed selection is not kept anywhere: the app has no undo for the removal, and the text it took is gone from the note.
- A repository whose folder cannot be read (for example, no permission) shows no section and no error.
- A notes file that is committed to git is visible to anyone with the repository, and the app does not change `.gitignore`.
- Nothing in a note or in the app tells an agent not to read it, and nothing stops one that does.
- When a repository is removed from the list, or its folder disappears, while its note is open with unsaved text, the text stays in the editor with a save error and the note cannot be left: selecting, creating and deleting all fail the same way. Only putting the editor text back to what the note held, or the folder coming back, unblocks it. Copying the text elsewhere does not. Quitting in this state drops the unsaved text without asking.
- A failed save is not retried by itself; the next edit tries again.
- Empty notes stay until they are deleted, so creating a note (the "+" or Cmd+N) and leaving it leaves an empty file in that repository (ignored by git only where the repository's `.gitignore` says so).
