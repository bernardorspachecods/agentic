---
bkf: document
description: "What the board section does: its five columns and where each card comes from (the tasks bkf lists and the repos' backlogs), adding, deleting, marking done, showing a task's window and starting a task through bkf, the drag, trash and key gestures, what is never touched, the one-second watch, and the known gaps."
tags: [behavior, board, tasks, backlog]
---

# Board section

The board is the Board section of the main window, titled "Agentic". The section is switched with the "Notes" and "Board" segmented control at the leading side of the window's toolbar, from the View menu ("Board", Cmd+2; "Notes" is Cmd+1; both can be changed in Settings, Shortcuts, see [settings.md](/docs/behavior/settings.md)). The menu bar panel's "Open Agentic" brings the window forward on the section last shown. The section shown is remembered across launches. The window has one sidebar for both sections: on Board it lists the repositories and the search field filters the cards. The board shows the tasks of every repo in the Settings list, or of one repo. The "+" sits in the toolbar right after the section control, in both sections: on Board it opens the Add To-do sheet, on Notes the New Note sheet. The notes section is described in [notes.md](/docs/behavior/notes.md); the repo list and the panel's repo rows in [repos.md](/docs/behavior/repos.md).

## Columns and cards

- Five columns of equal width, each with its name and its count: "To-do", "Working", "To be merged", "Failed" and "Done". Each column scrolls on its own.
- A task is one that `bkf task list` prints, and it sits in the column of its status. To-do tasks come first in "To-do", then the backlog entries. Done tasks are newest first. A task in "Failed" is one whose status `bkf` gives as failed.
- A task belongs to the repo whose folder is the task's folder (its path, compared as the app compares repo folders). A task whose folder no repo in the Settings list has is shown only while every repo is shown, labeled with the folder's last component.
- A backlog entry is a `###` section of a repo's `backlog.md` or `plans/backlog.md`, read as text. It is shown in "To-do" with the label "Backlog" and its file. An entry disappears from the board once a task of the same repo has it as its source, in any status, so a started entry is not shown twice.
- A repo whose folder is missing has no backlog on the board; its tasks still show.
- A card shows its title. The repo's name is shown only while no repo is selected, that is while the board shows every repo. A stored task also shows, above its title: its kind when it is not a plain task ("Handoff", "Coordinator", "Unit" or "Crew"; a kind this app does not know shows the text `bkf` printed); its attention when `bkf` gives one, as a label ("Waiting for input", "No activity", "Overdue", "Session ended", "Quota reached", "Launch failed", "Escalated" or "Paused", or the text `bkf` printed for a reason this app does not know), with the attention note under it; "Part of: <title>" when its parent is in the listing; and "1 child task" or "n child tasks" when tasks name it as their parent, whatever repo they are in. A working, to-be-merged or failed card shows its branch when `bkf` has one. A to-be-merged card shows its note; a failed card shows its exit code ("Exit code n") and its note. The first lines of the body are shown muted, at most three lines; an empty body shows nothing.
- The sidebar lists each repo whose folder exists, in the Settings order. Selecting a row is the repository filter: the board shows that repo's cards. No selected row shows every repo's cards, and that is how the board starts. When the Board section is shown, its sidebar list has the keyboard focus, so the selected repo shows in the accent color. A double-click anywhere on the sidebar list clears the selection, back to every repo; a single click selects the row at once, as usual. If the repo shown disappears from the list or its folder goes missing, the selection clears and the board shows every repo.
- Each repo row is the same row as in the Notes sidebar: a folder symbol, the repo's name and, at its trailing side, the number of its open cards: the To-do cards (stored and backlog), Working and To be merged. Failed counts as open, since it waits for the owner; Done is not counted. A row whose repo has a card in "To be merged" also shows a small dot before the count; the counts ignore the search and the repository filter.
- A repo row's chevron opens or closes it. Expanded, it shows one line per column that has a card, in this order, and none can be selected: "To-do n", "Working n", "To be merged n" (with the dot while n is above zero), "Failed n" and "Done n". A column with no card has no line, so a repo with cards in one column shows one line. The first four add up to the row's count; Done is listed but not counted. A repo with no card in any column has no lines and no chevron: its name still lines up with the others, and its row shows 0. Which repos are expanded is one set, shared with the Notes sidebar, so a repo open in one section is open in the other; it is remembered across launches. A repo seen for the first time is expanded.
- The search field in the sidebar filters the cards of all five columns. A card matches when every word of the query is found in its title or its body, ignoring case and accents, in any order: the same rule as the notes search. A blank query shows every card. Each section keeps its own query, so switching sections keeps both. While the query is not blank, every occurrence of its words in a card's title and body is highlighted with the system's find highlight, which is light on light and dark on dark. The highlight only marks the text; the card and its task are not changed.
- With no repo in the Settings list the board says to add repositories in Settings, and shows no columns.

## Actions

Each card's actions are in its context menu, which lists the primary action too. The primary action is also a button on the card: "Start…" on a to-do (stored or backlog) and on a failed task, "Show Window" on a working or to-be-merged task, and none on a done task. A card offers only what its kind allows.

| Card | Actions | Primary (button) |
| --- | --- | --- |
| Task in "To-do" | Start…, Delete | Start… |
| Task in "Working" or "To be merged" | Show Window, Mark Done | Show Window |
| Task in "Failed" | Start…, Show Window, Delete | Start… |
| Task in "Done" | Delete | none |
| Backlog entry | Start… | Start… |

A backlog entry is never deleted from the app.

- **Add To-do** ("+" beside the section control): a sheet with the repo (the selected repo, else the first one), a title and a multi-line description. Add stays disabled while the title is blank. It creates a task in "To-do" in the repo's folder, with the source `manual`. The title is cleaned as the task rule says (runs of whitespace become one space, at most 120 characters). Cancel changes nothing.
- The same sheet opens from the notes' "Add Selection to Board" (Cmd+Shift+T, changeable in Settings), prefilled from the selected text and with the source `notes:<note file name>`; see [notes.md](/docs/behavior/notes.md). The sheet belongs to the window, so it opens over the Notes section and the board's error alert shows there too. The app has one board, so the sheet is the same one the Board section adds to.
- **Delete**: asks "Delete task?", naming the title. Delete runs `bkf task delete`, and the task is gone from the board at the next listing. Cancel changes nothing.
- **Mark Done**: runs `bkf task done`, which moves a working or to-be-merged task to "Done". It is not offered on a failed task: `bkf` refuses that.
- **Show Window**: reads the task's tmux window from `bkf`'s listing, finds the iTerm window and tab that show it, selects them and brings iTerm forward. When the task has no window or its window is closed, the alert says "The task's window is closed." It only selects; nothing is closed, moved or resized.
- **Start…**: opens the "Start Task" sheet for the to-do, with its title. The sheet holds:
  - Agent: Claude or Codex (segmented).
  - Model: a text field. Its default is the model last used for that agent, else `opus` for Claude and `gpt-6-luna` for Codex.
  - Effort: Claude `low`, `medium`, `high`, `xhigh`, `max`; Codex `low`, `medium`, `high`, `xhigh`. Its default is the effort last used for that agent, else `high`.
  - Reviewer: a text field that may be empty, with the placeholder "Opus subagent, Codex or Me". Its default is the reviewer last used for that agent.
  - The sheet opens with the last agent used and that agent's last values. Switching the agent shows that agent's last values. The last agent, and each agent's last model, effort and reviewer, are kept in the user defaults; they are written only when a start is accepted, so a refused start changes nothing.
  - Start is disabled while the values are refused, and the reason is shown under the fields: the model and the effort take 1 to 40 letters, digits, dots, underscores or hyphens; the reviewer is at most 80 characters. Start is also disabled while a start runs, and Cancel too. Cancel closes the sheet otherwise.

A start runs in this order, and any failure stops it at that step:

1. Refused before anything runs, with one alert: the repo's folder is missing. The to-do stays where it is.
2. A backlog entry becomes a task first, through `bkf task new`: its heading is the title, its body the body, and its key the source. The entry then leaves the board. A failed start after this step leaves the task in "To-do".
3. The session name `bkf` gives the repo (`bkf launch --session-name`) is asked, and the repo's displayed iTerm window is brought forward, as Open Claude does, when a tmux client shows that session.
4. The prompt is written to a temporary file, and `bkf launch` starts the task with the chosen agent, model, effort, reviewer, the prompt file, the terminal size and no attach. `bkf` makes the task's worktree and window and starts the agent; the app makes neither. The temporary file is removed when the call returns. A missing `bkf` is one alert that says how to install it.
5. When no tmux client shows the session, one iTerm window attaches to it, placed as Settings says. A placement problem is shown as the alert. The card moves to "Working" at the next listing, as `bkf` reports it.

A failed task starts again the same way, with the same sheet: `bkf launch --task` takes it.

The prompt tells the agent its task, its body, its source and its reviewer. It names no folder and no command: the session starts in the task's worktree, and the `bkf` task hook gives the agent its signals, which move the card. The owner asks for the merge; Agentic does not merge.

Every failed action shows one alert ("Error", with a message) and changes nothing more. The alert for an iTerm permission problem names the Automation setting, as the repos flow does.

## Gestures

A gesture runs the action its card's menu offers, through the same code, so a gesture never does what the menu would not. The rules are in `BoardActions` (Core).

- **Drag to "Working"**: a to-do, backlog entry or failed card runs Start…, which opens its Start Task sheet. Nothing starts without the sheet.
- **Drag to "Done"**: a working or to-be-merged card runs Mark Done.
- Any other drop is refused: the column does not highlight for it, and nothing happens. A card dropped on the column it is already in is refused too.
- **Trash zone**: while a card is dragged, a zone labeled "Drop here to delete" appears under the columns. A card that offers Delete (a to-do, a failed task, a done task) lights the zone up; dropping it asks "Delete task?" as the menu does. A backlog entry, a working card and a to-be-merged card are never deletable, so the zone does not accept them.
- A drag is a gesture inside the window: it starts after a small movement of the pointer, a copy of the card follows the pointer, and the card left in its column is faded. Nothing is placed on the pasteboard, so a card released on the desktop or in another app does nothing and creates nothing.
- A card is dropped where the pointer is when the button is released. A release on a column that refuses the card, or anywhere outside the columns and the trash zone, does nothing. The column or the trash zone lights up only while the card is over it and would be accepted.
- The trash zone appears under the columns while a card is dragged, without moving the columns. Its drag ends on release; Escape during a drag cancels it with no action.
- **Selection**: a click on a card selects it, with an accent outline. The selected card is kept across reloads and cleared when it is no longer shown, whether it was filtered out, moved, deleted or its repo was left.
- **Keys**: they act on the selected card while the board holds the keyboard, which a click on a card gives it, and while no sheet or alert is open. Return runs the card's primary action (none on a done card). Delete or Backspace asks to delete it when it offers Delete. Escape clears the selection. The search field and the sidebar take the keyboard, so the keys do nothing there.

## What is never touched

- A repo's backlog files and every other file in a repo: the board only reads the two backlog files.
- Worktrees and branches: the app never creates, removes or changes one. `bkf` makes a task's worktree when the task starts.
- tmux windows and sessions, and iTerm windows other than the one a Show Window selects.
- The task store itself: the app reads it only through `bkf`.
- The Settings list.

## Changes made outside the app

While the Board section is shown and the window can be seen, even when another app is active, the board checks once per second whether the task store changed, and reads the backlogs of the repos. It lists `bkf` only when the store's generation changed, and on the first tick, after a resume and after one of its own actions. It publishes only a change, so a task created, moved or deleted by an agent, or a backlog entry added in a repo, shows within about a second. When the section is left, the window closes, the app is hidden or the window is covered completely by others, reading stops; it resumes when the section appears, the window can be seen again or the app becomes active.

## Known gaps

- A drag over a scrolling column may also scroll that column; whether that happens is not checked.
- Cards cannot be reordered by dragging; a column keeps the order `bkf` and the backlog give.
- Nothing can be dropped on "To-do", "To be merged" or "Failed", and a card cannot be dragged to another app or a repo's folder.
- A drag starts from the card; whether a press on the card's button can start one is up to the system.
- A start types nothing into a window: `bkf` starts the agent. Whether the agent is ready to read the prompt is `bkf`'s business, and the card shows what `bkf` reports.
- A task whose window was closed cannot be told apart from a failed tmux query: both show "The task's window is closed."
- Show Window depends on iTerm showing the task's window. A window shown only by another tmux client is not found.
- A card remembers its tmux window by id (`@N`). tmux numbers windows again from the start when its server restarts, so after a restart an old card's Show Window may select another window.
- The Done column lists every done task; nothing is archived or limited.
- Reading happens about once a second, so a change shows late by up to that interval.
- A failed listing (for example `bkf` is not installed) keeps the last tasks shown and puts its message in the footer. The listing is tried again at the next store change, resume or action, not every second.
- An unreadable task file that `bkf` names is only counted in the footer; it cannot be opened or removed from the board.
- A to-do of a folder no repo in the list has starts from the all-repositories view only, since a single repo's view does not show it.
