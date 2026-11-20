---
bkf: document
description: "What the board section does: its columns and where each card comes from (stored tasks and repo backlogs), adding, deleting, marking done and showing a task's window, what is never touched, the one-second reload, and the known gaps."
tags: [behavior, board, tasks, backlog]
---

# Board section

The board is the Board section of the main window, titled "Agentic". The section is switched with the "Notes" and "Board" segmented control at the leading side of the window's toolbar, from the View menu ("Board", Cmd+2; "Notes" is Cmd+1; both can be changed in Settings, Shortcuts, see [settings.md](/docs/behavior/settings.md)). The menu bar panel's "Open Agentic" brings the window forward on the section last shown. The section shown is remembered across launches. The window has one sidebar for both sections: on Board it lists the repositories and the search field filters the cards. The board shows the tasks of every repo in the Settings list, or of one repo. The "+" sits in the toolbar right after the section control, in both sections: on Board it opens the Add To-do sheet, on Notes the New Note sheet. The notes section is described in [notes.md](/docs/behavior/notes.md); the repo list and the panel's repo rows in [repos.md](/docs/behavior/repos.md).

## Columns and cards

- Four columns of equal width, each with its name and its count: "To-do", "Working", "To be merged" and "Done". Each column scrolls on its own.
- A stored task is a file in the task folder (`Agentic/tasks` under Application Support), and it sits in the column of its status. To-do tasks come first in "To-do", then the backlog entries. Done tasks are newest first.
- A backlog entry is a `###` section of a repo's `backlog.md` or `plans/backlog.md`, read as text. It is shown in "To-do" with the label "Backlog" and its file. An entry disappears from the board once a task of the same repo has it as its source, in any status, so a started entry is not shown twice.
- A repo whose folder is missing has no backlog on the board; its stored tasks still show.
- A card shows its title. The repo's name is shown only while no repo is selected, that is while the board shows every repo. A working or to-be-merged card shows its branch when one is set, and a to-be-merged card its ready note. The first lines of the body are shown muted, at most three lines; an empty body shows nothing.
- The sidebar lists each repo whose folder exists, in the Settings order. Selecting a row is the repository filter: the board shows that repo's cards. No selected row shows every repo's cards, and that is how the board starts. When the Board section is shown, its sidebar list has the keyboard focus, so the selected repo shows in the accent color. A double-click anywhere on the sidebar list clears the selection, back to every repo; a single click selects the row at once, as usual. If the repo shown disappears from the list or its folder goes missing, the selection clears and the board shows every repo.
- Each repo row is the same row as in the Notes sidebar: a folder symbol, the repo's name and, at its trailing side, the number of its open cards: the To-do cards (stored and backlog), Working and To be merged. Done is not counted. A row whose repo has a card in "To be merged" also shows a small dot before the count; the counts ignore the search and the repository filter.
- A repo row's chevron opens or closes it. Expanded, it shows one line per column that has a card, in this order, and none can be selected: "To-do n", "Working n", "To be merged n" (with the dot while n is above zero) and "Done n". A column with no card has no line, so a repo with cards in one column shows one line. The first three add up to the row's count; Done is listed but not counted. A repo with no card in any column has no lines and no chevron: its name still lines up with the others, and its row shows 0. Which repos are expanded is one set, shared with the Notes sidebar, so a repo open in one section is open in the other; it is remembered across launches. A repo seen for the first time is expanded.
- The search field in the sidebar filters the cards of all four columns. A card matches when every word of the query is found in its title or its body, ignoring case and accents, in any order: the same rule as the notes search. A blank query shows every card. Each section keeps its own query, so switching sections keeps both. While the query is not blank, every occurrence of its words in a card's title and body is highlighted with the system's find highlight, which is light on light and dark on dark. The highlight only marks the text; the card and its task file are not changed.
- With no repo in the Settings list the board says to add repositories in Settings, and shows no columns.

## Actions

Each card's actions are in its context menu, which lists the primary action too. The primary action is also a button on the card: "Start…" on a to-do (stored or backlog), "Show Window" on a working or to-be-merged task, and none on a done task. A card offers only what its kind allows.

| Card | Actions | Primary (button) |
| --- | --- | --- |
| Stored task in "To-do" | Start…, Delete | Start… |
| Stored task in "Working" or "To be merged" | Show Window, Mark Done | Show Window |
| Stored task in "Done" | Delete | none |
| Backlog entry | Start… | Start… |

A backlog entry is never deleted from the app.

- **Add To-do** ("+" beside the section control): a sheet with the repo (the selected repo, else the first one), a title and a multi-line description. Add stays disabled while the title is blank. It creates a stored task in "To-do" with the source `manual`. The title is cleaned as the task rule says (runs of whitespace become one space, at most 120 characters). Cancel changes nothing.
- The same sheet opens from the notes' "Add Selection to Board" (Cmd+Shift+T, changeable in Settings), prefilled from the selected text and with the source `notes:<note file name>`; see [notes.md](/docs/behavior/notes.md). The sheet belongs to the window, so it opens over the Notes section and the board's error alert shows there too. The app has one board, so the sheet is the same one the Board section adds to.
- **Delete**: asks "Delete task?", naming the title, and says the worktree, branch and tmux window are not touched. Delete removes the task's file and its prompt file (`<id>.prompt.md`). Cancel changes nothing.
- **Mark Done**: moves a working or to-be-merged task to "Done" and sets its update time.
- **Show Window**: finds the iTerm window and tab that show the task's tmux window, selects them and brings iTerm forward. When the task has no window or its window is closed, the alert says "The task's window is closed." It only selects; nothing is closed, moved or resized.
- **Start…**: opens the "Start Task" sheet for the to-do, with its title. The sheet holds:
  - Agent: Claude or Codex (segmented).
  - Model: a text field. Its default is the model last used for that agent, else `opus` for Claude and `gpt-6-luna` for Codex.
  - Effort: Claude `low`, `medium`, `high`, `xhigh`, `max`; Codex `low`, `medium`, `high`, `xhigh`. Its default is the effort last used for that agent, else `high`.
  - Reviewer: a text field that may be empty, with the placeholder "Opus subagent, Codex or Me". Its default is the reviewer last used for that agent.
  - The sheet opens with the last agent used and that agent's last values. Switching the agent shows that agent's last values. The last agent, and each agent's last model, effort and reviewer, are kept in the user defaults; they are written only when a start is accepted, so a refused start changes nothing.
  - Start is disabled while the values are refused, and the reason is shown under the fields: the model and the effort take 1 to 40 letters, digits, dots, underscores or hyphens; the reviewer is at most 80 characters. Start is also disabled while a start runs, and Cancel too. Cancel closes the sheet otherwise.

A start runs in this order, and any failure stops it at that step:

1. Refused before anything runs, with one alert: the repo is no longer in the Settings list, its folder is missing, or the agent launcher (`Contents/MacOS/agentic-task` in the app) is missing or not executable, which is the case when the app was not built by `scripts/build-app.sh`. The to-do stays where it is.
2. A backlog entry becomes a stored to-do first: its heading is the title, its body the body, and its key the source. The entry then leaves the board. A failed start after this step leaves the to-do in "To-do" as a stored task.
3. The repo's displayed iTerm window is brought forward, as Open Claude does, when a tmux client shows the repo's session.
4. The task's git worktree and branch are made (or reused when they are already on the task's branch), the prompt is written to `<id>.prompt.md` in the task folder, and a tmux window opens in the repo's session with the environment `AGENTIC_TASK` and `AGENTIC_TASKS_DIR`. The window is named after the title. Its first command is the agent, with the model, the effort and the prompt file. A repo that is not a git repository has no worktree; the agent works in the repo's folder.
5. The card moves to "Working", with its agent, model, effort, reviewer, worktree, branch and window.
6. When no tmux client shows the session, one iTerm window attaches to it, placed as Settings says. A placement problem is shown as the alert, and the card stays in "Working".

The prompt tells the agent its task, its body and source, where to work (the worktree and its branch, or the repo's folder), who reviews, and the two signals it sends: `ready --note` to move the card to "To be merged", and `done` after the owner has merged the branch. The owner asks for the merge; Agentic does not merge.

Every failed action shows one alert ("Error", with a message) and changes nothing more. The alert for an iTerm permission problem names the Automation setting, as the repos flow does.

## What is never touched

- A repo's backlog files and every other file in a repo: the board only reads the two backlog files.
- Worktrees and branches, in any repo.
- tmux windows and sessions, and iTerm windows other than the one a Show Window selects.
- The Settings list.

## Changes made outside the app

While the Board section is shown and the app is active, the board reads the task folder and the backlogs of the repos once per second. It publishes only a change, so a task created, moved or deleted by an agent, or a backlog entry added in a repo, shows within about a second. When the section is left, the window closes or the app resigns active, reading stops; it resumes when the section appears or the app becomes active again.

## Known gaps

- There is no drag and drop between columns.
- A start types the agent's command into the new tmux window, so it depends on the shell being ready and on `claude` or `codex` being in its PATH, as Open Claude does. If the shell is not ready, the command may be lost, and the card still moves to "Working".
- A start that fails after the worktree is made leaves that worktree in place; the next start of the task reuses it.
- A start does not check that the repo's default branch is clean or that the agent is installed; the tmux window shows what happens.
- A task whose window was closed cannot be told apart from a failed tmux query: both show "The task's window is closed."
- Show Window depends on iTerm showing the task's window. A window shown only by another tmux client is not found.
- A card remembers its tmux window by id (`@N`). tmux numbers windows again from the start when its server restarts, so after a restart an old card's Show Window may select another window.
- Delete does not stop a running agent or close its window; the window stays in tmux.
- The Done column lists every done task; nothing is archived or limited.
- Reading happens about once a second, so a change shows late by up to that interval.
- An unreadable task file is only counted in the footer and named there; it cannot be opened or removed from the board.
