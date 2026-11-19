---
bkf: document
description: "What the board window does: its columns and where each card comes from (stored tasks and repo backlogs), adding, deleting, marking done and showing a task's window, what is never touched, the one-second reload, and the known gaps."
tags: [behavior, board, tasks, backlog]
---

# Board window

The board is the second window of the app, titled "Board". It opens from the Window menu ("Board", Cmd+Shift+B) and from the "Open Board" row of the menu bar panel, just below "Open Agentic". It shows the tasks of every repo in the Settings list, or of one repo. The notes window is described in [notes.md](/docs/behavior/notes.md); the repo list and the panel's repo rows in [repos.md](/docs/behavior/repos.md).

## Columns and cards

- Four columns of equal width, each with its name and its count: "To-do", "Working", "To be merged" and "Done". Each column scrolls on its own.
- A stored task is a file in the task folder (`Agentic/tasks` under Application Support), and it sits in the column of its status. To-do tasks come first in "To-do", then the backlog entries. Done tasks are newest first.
- A backlog entry is a `###` section of a repo's `backlog.md` or `plans/backlog.md`, read as text. It is shown in "To-do" with the label "Backlog" and its file. An entry disappears from the board once a task of the same repo has it as its source, in any status, so a started entry is not shown twice.
- A repo whose folder is missing has no backlog on the board; its stored tasks still show.
- A card shows its title. The repo's name is shown only while "All Repositories" is selected. A working or to-be-merged card shows its branch when one is set, and a to-be-merged card its ready note. The first lines of the body are shown muted, at most three lines; an empty body shows nothing.
- The repository picker at the top shows "All Repositories" or one repo, among those whose folder exists. If the repo shown disappears from the list or its folder goes missing, the board returns to "All Repositories".
- With no repo in the Settings list the board says to add repositories in Settings, and shows no columns.

## Actions

Each card's actions are in its context menu. A card offers only what its kind allows.

| Card | Actions |
| --- | --- |
| Stored task in "To-do" or "Done" | Delete |
| Stored task in "Working" or "To be merged" | Show Window, Mark Done |
| Backlog entry | none; it is started from the board in a later change, and never deleted from the app |

- **Add To-do** ("+" at the top right): a sheet with the repo (the selected repo, else the first one), a title and a multi-line description. Add stays disabled while the title is blank. It creates a stored task in "To-do" with the source `manual`. The title is cleaned as the task rule says (runs of whitespace become one space, at most 120 characters). Cancel changes nothing.
- **Delete**: asks "Delete task?", naming the title, and says the worktree, branch and tmux window are not touched. Delete removes the task's file and its prompt file (`<id>.prompt.md`). Cancel changes nothing.
- **Mark Done**: moves a working or to-be-merged task to "Done" and sets its update time.
- **Show Window**: finds the iTerm window and tab that show the task's tmux window, selects them and brings iTerm forward. When the task has no window or its window is closed, the alert says "The task's window is closed." It only selects; nothing is closed, moved or resized.

Every failed action shows one alert ("Error", with a message) and changes nothing more. The alert for an iTerm permission problem names the Automation setting, as the repos flow does.

## What is never touched

- A repo's backlog files and every other file in a repo: the board only reads the two backlog files.
- Worktrees and branches, in any repo.
- tmux windows and sessions, and iTerm windows other than the one a Show Window selects.
- The Settings list.

## Changes made outside the app

While the board is visible and the app is active, the board reads the task folder and the backlogs of the repos once per second. It publishes only a change, so a task created, moved or deleted by an agent, or a backlog entry added in a repo, shows within about a second. When the window is hidden or the app resigns active, reading stops; it resumes when the window appears or the app becomes active again.

## Known gaps

- Starting a to-do from the board is not done yet; the card's menu has no Start action.
- There is no drag and drop between columns.
- The actions are in the context menu only; a card has no buttons of its own.
- A task whose window was closed cannot be told apart from a failed tmux query: both show "The task's window is closed."
- Show Window depends on iTerm showing the task's window. A window shown only by another tmux client is not found.
- Delete does not stop a running agent or close its window; the window stays in tmux.
- The Done column lists every done task; nothing is archived or limited.
- Reading happens about once a second, so a change shows late by up to that interval.
- An unreadable task file is only counted in the footer and named there; it cannot be opened or removed from the board.
