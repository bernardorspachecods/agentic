---
bkf: document
description: "The Board section's four columns, folded unit summaries, older Done cards, repository filters and counts, task actions and gestures, refresh rules, and known gaps."
tags: [behavior, board, tasks, backlog]
---

# Board section

The main window's toolbar and View menu switch between Notes and Board. Board defaults to Cmd+2 and Notes to Cmd+1. The shortcuts can be changed in Settings. Open Agentic in the menu bar brings the window forward on the last section shown, which is remembered across launches. The sections share a sidebar and a toolbar Add button. [Settings](/docs/behavior/settings.md) and the [Notes section](/docs/behavior/notes.md) describe the corresponding controls.

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Where a task or backlog entry appears, how units fold, and how to reveal older Done cards | [Columns and cards](#columns-and-cards) |
| How to filter cards and read the repository counts and dot | [Sidebar and search](#sidebar-and-search) |
| Which menu and button actions each card offers, and how adding and starting work | [Actions](#actions) |
| Where cards can be dropped and how selection and keys work | [Gestures](#gestures) |
| What the board can read and change | [Boundaries](#boundaries) |
| When external task and backlog changes appear | [Changes made outside the app](#changes-made-outside-the-app) |
| Known gaps | [Known gaps](#known-gaps) |

## Columns and cards

The board has four equal-width columns. Each scrolls independently and shows its name and the number of cards shown in it. Tasks come from `bkf task list` and open tasks keep their listing order.

| Column | Cards |
| --- | --- |
| To-do | To-do tasks, then unstarted backlog entries by repository path and file order. |
| Working | Working tasks without an attention reason. |
| Needs you | Working tasks with an attention reason, tasks in review, and failed tasks. |
| Done | Done tasks updated within the last 24 hours, with older cards available below them. |

Done uses the task's update time, newest first within each group. The recent group includes both ends of the 24-hour interval up to now. Timestamps outside that interval belong to the older group. Unreadable timestamps sort last. Older cards start hidden at each launch. When any match the current repository and search filters, the column ends with an “n older” button, such as “1 older.” It reveals those cards beneath the recent ones and changes to “Hide older.” The revealed cards offer the same menu, selection, keys, and trash gesture as recent Done cards.

A task belongs to the repository that matches its folder. Tasks from an unlisted folder appear in the all-repositories view, labeled with the folder's last component. A missing repository folder contributes no backlog, but its tasks can still appear.

A backlog entry is a third-level heading section in `backlog.md` or `plans/backlog.md`. Its card shows “Backlog” and the file. A task in any status with that entry as its source hides the entry for the same repository, so a started entry appears once.

A unit whose parent is in the full listing folds into that parent, even across repository filters. A unit with no listed parent appears by status. A parent card's “Units” line counts its to-do and working units as running, then units in review, then failed units. It omits zero counts and joins the remaining parts with commas, as in “Units: 2 running, 3 in review.” Done units stay folded and add nothing to the line. The separate child task count covers non-unit children.

Cards show the title and up to three lines of the body. The repository name appears in the all-repositories view. Task cards also show a non-default kind, an attention reason and its note, and the title of a listed parent when applicable. Working, review, and failed task cards show a recorded branch. Review and failed task cards show a recorded task note, and failed task cards show a recorded exit code.

With an empty repository list in Settings, the board prompts the user to add a repository and hides the columns.

## Sidebar and search

The sidebar lists repositories whose folders exist, in Settings order. The board starts with all repositories shown. One click selects a repository and filters the cards. Double-clicking anywhere on the list clears that filter, as does removal or disappearance of the selected repository. The sidebar takes keyboard focus when Board is shown.

Each repository row shows a folder symbol, name, and open card count. The count totals To-do, Working, and Needs you. The attention dot appears when the repository has a Needs you card. Expanding the row lists each nonempty column with its count in board order, with a dot on Needs you. The column lines cannot be selected. The Done line counts both recent and older cards. All sidebar counts use the unfiltered cards and exclude folded units. A repository with no cards shows 0 and has no chevron.

Board and Notes share which repositories are expanded. That state is remembered across launches, and a repository starts expanded the first time it is seen.

The search field filters every column, including both Done groups. Every query word must occur in a card's title or body, in any order, ignoring case and accents. A blank query includes every card in scope. The query highlights matching text in the title and body preview and leaves the stored task alone. Board and Notes keep their own queries when switching sections.

## Actions

Each card's context menu lists its actions. The primary action also appears as a button on the card. Show Window is offered only for a task with a recorded tmux window and a status that allows the action.

| Card | Menu actions | Primary button |
| --- | --- | --- |
| To-do task | Start…, Delete | Start… |
| Backlog entry | Start… | Start… |
| Working task, including one in Needs you, or task in review | Show Window when available, Mark Done | Show Window when available |
| Failed task | Start…, Show Window when available, Delete | Start… |
| Done task | Delete | None |

- **Add To-do** opens from the toolbar Add button. Choose the repository (the selected repository or the first available one by default), enter a title and an optional description, and click Add. Add requires a repository and a nonblank title. The title collapses runs of whitespace and is limited to 120 characters. The task is created through `bkf task new` with source `manual`. Add Selection to Board opens the same sheet over Notes with a draft and a note source. [Add Selection to Board](/docs/behavior/notes.md#adding-the-selection-to-the-board) describes the draft and source rules.
- **Delete** asks “Delete task?” with the title before running `bkf task delete`. Cancel leaves the task in place.
- **Mark Done** moves a working or review task to Done through `bkf task done`.
- **Show Window** looks up the recorded tmux window's panes, selects the matching iTerm tab and window, and brings iTerm forward. A closed tmux window produces “The task's window is closed.”
- **Start…** opens Start Task with the card's title. The sheet offers a mode (Free, Implement, or Talk only), then two groups: Implementer (agent, model, effort) and Review (the reviewer). Every row has its label. Claude offers the models `opus`, `sonnet`, and `haiku` and the efforts `low`, `medium`, `high`, `xhigh`, and `max`; it defaults to `opus`. Codex offers `gpt-6-luna` and the efforts `low`, `medium`, `high`, and `xhigh`. Both default to `high`. The reviewer is None (the default), Me, Opus subagent, Sonnet subagent, Haiku subagent, or Codex. Implement starts the agent right away (the prompt begins `w:`); Talk only blocks changes (the prompt begins `t:`); Free adds no prefix. The last accepted agent, mode, and each agent's most recent model, effort, and reviewer are remembered. A remembered model or reviewer that is not in its list stays as an extra choice. Invalid values disable Start and show the reason. Start and Cancel are disabled while a start runs.

Starting requires the repository folder to exist. A backlog entry first becomes a task with its heading, body, and backlog source. If the subsequent launch fails, the new To-do stays on the board. A failed task starts again with the same task ID.

The board asks `bkf` for the repository's session name and brings its displayed iTerm window forward when a tmux client already shows the session. It then calls `bkf launch` with the selected agent, model, effort, reviewer, terminal size, and a temporary prompt file. The prompt supplies the mode prefix, title, body, source, and reviewer. `bkf` manages the worktree and starts the agent. When the session needs a client, Agentic attaches a single iTerm window using the placement in Settings. The next listing decides where the card appears.

Action errors are shown in an alert. The alert for a missing `bkf` explains how to install it. The alert for an iTerm permission problem points to Automation settings. [Repositories](/docs/behavior/repos.md) describes the shared session and permission workflow.

## Gestures

A gesture runs the same action as the card's menu. A dragged copy follows the pointer, and the source card fades. The gesture stays inside the app and puts nothing on the pasteboard. The target under the pointer highlights only when it accepts the card. Releasing over a refused target, outside the board, or pressing Escape during the drag leaves the task alone.

| Drop target | Result |
| --- | --- |
| Working | Opens Start Task for a To-do task, backlog entry, or failed task. |
| Done | Runs Mark Done for a working or review task, including an eligible card in Needs you. |
| To-do or Needs you | Refuses every drop. |
| Drop here to delete | Appears during a drag without moving the columns. Accepts a To-do, failed, or Done task and asks for confirmation. |

Clicking a card selects it with an accent outline. The selection survives reloads while the card is still shown and clears when it disappears, including when its older Done group is hidden. While the board has keyboard focus and no sheet or alert is open, Return runs the selected card's primary action, Delete or Backspace asks to delete an eligible task, and Escape clears the selection or cancels a drag. The sidebar and search field take focus away from the board.

## Boundaries

The board reads backlog files and leaves them untouched. It works with the task store through `bkf`, which owns task changes, worktrees, branches, and agent launches. Agentic leaves merging to the owner. Show Window only selects an existing iTerm tab and window. Repository settings are managed in [Settings](/docs/behavior/settings.md).

## Changes made outside the app

While Board is shown and the window is visible, the board checks the task store generation and reads the available repositories' backlogs once per second, including while another app is active. It asks `bkf` for a new listing when the generation changes, on the first tick, after the watch resumes, and after its own task actions. It publishes changes as they arrive. Leaving Board, closing the window, hiding the app, or covering its window stops the watch.

## Known gaps

- Cards keep their derived order. Dragging cannot reorder them or export them to another app or folder. The system decides whether a drag that begins on a card button works or whether a drag over a scrolling column also scrolls it.
- Show Window depends on an iTerm tab displaying the task's tmux window. A failed pane query is reported as a closed window. After a tmux server restart, an old window ID can point to a different window.
- Done retains every listed done task. Hiding older cards changes visibility only.
- External changes can take about a second to appear. A listing failure keeps the last successful tasks and shows a footer message. The listing is retried on a store change, resume, or action.
- Unreadable task files are counted in the footer. Their contents and removal are outside the board.
