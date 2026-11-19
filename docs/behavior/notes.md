---
bkf: document
description: "What the notes window does: the list and search, creating, deleting and editing notes, when text is saved, and the known gaps."
tags: [behavior, notes, saving]
---

# Notes window

The app is one window titled "Agentic". This document describes its **Notas** mode: a sidebar and an editor. The sidebar's switch between Notas and Repos, and the Repos mode, are described in [repos](/docs/behavior/repos.md). The usage footer at the bottom of the sidebar, shown in both modes, is described in [usage](/docs/behavior/usage.md). Notes are the `.md` files in `~/agentic-notes`; there is no folder picker yet.

## List and search

- The sidebar lists every note with its title: the first line with text, without leading `#`, list, task or quote markers, without `**`, `__`, `~~` and backticks, and without one `*` or `_` at each end. `snake_case` keeps its underscores. A line that is only markers does not count. The most recently modified comes first; the time is not shown.
- The search field filters by name and text, ignoring case and accents. Every word must match, in any order.
- An empty folder shows "Sem notas"; a search with no match shows "Sem resultados".

## Creating, selecting and deleting

- New note (toolbar button or Cmd+N) creates an empty note, selects it and puts the cursor in the editor.
- Selecting a note opens it in the editor. With no selection the editor shows "Escolhe ou cria uma nota".
- Delete (context menu on a row, or the menu item for the selected note; it has no keyboard shortcut) moves the note to the Trash without asking. If the deleted note was selected, the note that takes its place in the list is selected.
- A blank note (empty or whitespace only) is removed for good, not to the Trash, when the selection moves to another note, when a new note is created, and on quit. The note in the editor is never removed. Notes with any text are never removed this way.

## Editing and saving

- Text is saved automatically half a second after the last keystroke.
- Pending text is also saved before the selection changes, before a note is deleted, and when the app resigns active or quits.

## Changes made outside the app

Another program, typically an agent editing `.md` files, can create, change or delete notes in the folder while the app is open. The app follows the files; the files are the source of truth, and no text is lost on either side.

- While the app is active it checks the folder once per second. The check reads only file names and modification dates, never note content. When anything differs the list refreshes, respecting the current search. When the app becomes active again it checks at once; when it resigns active, checking stops.
- The open note is read only when its own file changed. The app compares the text it last read or wrote, the editor text and the disk text, and then:
  - Unchanged: nothing happens.
  - Disk changed, the editor has no unsaved text: the editor shows the disk text, with no banner.
  - Disk changed to exactly what the editor holds: nothing is shown; the app takes the disk text as the last read text.
  - Disk changed and the editor has unsaved text: autosave of that note pauses and a banner appears above the editor, "Esta nota foi alterada fora da app.", with two buttons. "Manter a minha versão" writes the editor text over the disk text and resumes autosave. "Usar a do disco" first saves the editor text as a new note, then shows the disk text and resumes autosave.
  - File gone (deleted or renamed outside): with no unsaved text the note is deselected silently; with unsaved text the text is saved as a new note, which is selected.
- Leaving a note while a conflict is pending (selecting another note, creating or deleting a note, quitting) saves the editor text as a new note, and the disk version stays as the other program wrote it.
- A note the app just saved is never treated as changed from outside, because the comparison is by text.

## Formatting

- Formatar menu: Negrito (Cmd+B), Título 1, Título 2 and Título 3 (Cmd+1, Cmd+2, Cmd+3). They act on the note in the editor and are disabled when no note is selected. No other shortcut is added.

## Images

- Paste: an image file copied in Finder is copied into `assets/` (its name keeps the original name, made safe, with a timestamp prefix). A screenshot (image data with no text or HTML on the clipboard) is saved as PNG in `assets/`. Both insert `![](assets/<name>)`. Any other paste, including an image copied from a web page, pastes as text as before.
- Images show in the editor, including one pasted just now.
- Images are never listed as notes and are not removed when a note is deleted.
- A note that was not changed is not written. The title in the list follows the first line of the saved text.
- If a save fails, an error appears, the text stays in the editor, and the selection does not change.

## Known gaps

- Outside changes are found by polling, about one second late. A note changed twice within one second shows only its last state.
- Reloading the open note from disk may move the cursor and resets the editor's undo history.
- There is no merge of two versions of a note and no diff; the conflict banner only chooses one of the two texts, the other is kept as a note.
- Only bold and headings are formatting commands; italic, lists, quotes, code and highlight are not available. There is no toolbar for formatting.
- Images cannot be resized, dragged in, picked, or removed when no note refers to them.
- Notes in subfolders are not shown; only `.md` files directly in the folder are listed.
- A failed save is not retried by itself; the next edit tries again.
