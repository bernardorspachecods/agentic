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

A unit whose parent is in the full listing folds into that parent, even across repository filters. A unit with no listed parent appears by status. A parent card's “Units” line counts its to-do and working units as running, then units in review, then failed units. It omits zero counts and joins the remaining parts with commas, as in “Units: 2 running, 3 in review.” Done units stay folded and add nothing to the line. The line is not shown on cards in Working. The separate child task count covers non-unit children.

Cards show the title and up to three lines of the body. The repository name appears in the all-repositories view. Task cards also show a non-default kind, an attention reason and its note, and the title of a listed parent when applicable. In Needs you, a waiting-for-input reason and its note are not shown, because the column already says it; other reasons are shown. The Units line is not shown in Working. Working, review, and failed task cards show a recorded branch. Review and failed task cards show a recorded task note, and failed task cards show a recorded exit code.

With an empty repository list in Settings, the board prompts the user to add a repository and hides the columns.

## Sidebar and search

The sidebar lists repositories whose folders exist, in Settings order. The board starts with all repositories shown. One click selects a repository and filters the cards. Double-clicking anywhere on the list clears that filter, as does removal or disappearance of the selected repository. The sidebar takes keyboard focus when Board is shown.

Each repository row shows a folder symbol, name, and open card count. The count totals To-do, Working, and Needs you. The attention dot appears when the repository has a Needs you card. Expanding the row lists each nonempty column with its count in board order, with a dot on Needs you. The column lines cannot be selected. The Done line counts both recent and older cards. All sidebar counts use the unfiltered cards and exclude folded units. A repository with no cards shows 0 and has no chevron.

Board and Notes share which repositories are expanded. That state is remembered across launches, and a repository starts expanded the first time it is seen.

The search field filters every column, including both Done groups. Every query word must occur in a card's title or body, in any order, ignoring case and accents. A blank query includes every card in scope. The query highlights matching text in the title and body preview and leaves the stored task alone. Board and Notes keep their own queries when switching sections.

## Actions

The primary action appears as a button on the card. The card's other actions are in its context menu, opened with a right click. The menu never repeats the primary button, and a card with no other actions has no context menu. Show Window is offered only for a task with a recorded tmux window and a status that allows the action. Mark Done is offered only for a review task: the agent of a working task is still running, so a working card offers no Mark Done.

| Card | Primary button | Menu actions |
| --- | --- | --- |
| To-do task | Start | Delete |
| Backlog entry | Start | None |
| Working task with a window | Show Window | None |
| Working task without a window | None | None |
| Review task with a window | Show Window | Mark Done |
| Review task without a window | None | Mark Done |
| Failed task with a window | Start | Show Window, Delete |
| Failed task without a window | Start | Delete |
| Done task | None | Delete |

Drops and the Delete key use the full action list of the card, not the menu: a drop on Working starts a to-do or backlog entry, and the trash zone or Delete key deletes a card that offers Delete. Mark Done is not a drop: it stays in the card's menu.

A card's title is its most prominent line. Its repo, kind, parent, child count, units, branch, and note lines are smaller secondary text, and the body preview is the quietest line.

- **Add To-do** opens from the toolbar Add button. Choose the repository (the selected repository or the first available one by default), enter a title and an optional description, and click Add. Add requires a repository and a nonblank title. The title collapses runs of whitespace and is limited to 120 characters. The task is created through `bkf task new` with source `manual`. Add Selection to Board opens the same sheet over Notes with a draft and a note source. [Add Selection to Board](/docs/behavior/notes.md#adding-the-selection-to-the-board) describes the draft and source rules.
- **Delete** asks “Delete task?” with the title before running `bkf task delete`. Cancel leaves the task in place.
- **Mark Done** moves a review task to Done through `bkf task done`. Working tasks do not offer it.
- **Show Window** looks up the recorded tmux window's panes, selects the matching iTerm tab and window, and brings iTerm forward. A closed tmux window produces “The task's window is closed.”
- **Start** opens Start Task with the card's title as its largest line. The sheet has three parts. **Session** holds the agent (Claude or Codex), model, and effort of the model that opens in the session, and its Role, Implementer or Reviewer. The other part is titled **Review** when the session implements and **Implementation** when it reviews. Its row (Reviewer or Implementer) is Independent or None; Choosing Reviewer for the session switches this row to Independent, since a reviewing session almost always has a separate implementer; Independent shows its own agent, model, and effort, and None means the session does both roles with no separate review. **Mode** is Free, Implement, or Talk only. Claude offers the models `opus`, `sonnet`, and `haiku` and the efforts `low`, `medium`, `high`, `xhigh`, and `max`; it defaults to `opus`. Codex offers `gpt-6-luna` and the efforts `low`, `medium`, `high`, and `xhigh`. Both default to `high`. Implement starts the agent right away (the prompt begins `w:`); Talk only blocks changes (the prompt begins `t:`); Free adds no prefix. The sheet remembers the last mode, session role, Pairing, and each agent of the session and the other model, and for each of them and each agent the last model and effort. A remembered model that is not in its list stays as an extra choice. Invalid values disable Start and show the reason above the buttons. No control but the buttons shows a focus ring when the sheet opens. Start and Cancel are disabled while a start runs.

Starting requires the repository folder to exist. A backlog entry first becomes a task with its heading, body, and backlog source. If the subsequent launch fails, the new To-do stays on the board. A failed task starts again with the same task ID.

The board asks `bkf` for the repository's session name and brings its displayed iTerm window forward when a tmux client already shows the session. It then calls `bkf launch` with the selected agent, model, effort, reviewer, terminal size, and a temporary prompt file. The prompt supplies the mode prefix, title, body, source, and the other role: the other model when the session implements, or the instruction to send the work to it when the session reviews. `--reviewer` is that model's name, "This session" when the session reviews, and omitted when there is no other model. `bkf` manages the worktree and starts the agent. When the session needs a client, Agentic attaches a single iTerm window using the placement in Settings. The next listing decides where the card appears.

Action errors are shown in an alert. The alert for a missing `bkf` explains how to install it. The alert for an iTerm permission problem points to Automation settings. [Repositories](/docs/behavior/repos.md) describes the shared session and permission workflow.

## Gestures

A gesture runs the same action as the card's menu. A dragged copy follows the pointer, and the source card fades. The gesture stays inside the app and puts nothing on the pasteboard. The target under the pointer highlights only when it accepts the card. Releasing over a refused target, outside the board, or pressing Escape during the drag leaves the task alone.

Only some cards can be dragged. Cards in Working and Needs you never start a drag: no ghost, no trash zone and no highlight. A To-do or Done card starts a drag only when a drop would do something: a To-do task or backlog entry can be dropped on Working, and a To-do or Done task can be dropped on the trash zone. Their cards stay selectable and keep their buttons and menus. Use the card's button or menu for the actions of the other cards, such as Mark Done for a review task.

| Drop target | Result |
| --- | --- |
| Working | Opens Start Task for a To-do task or backlog entry. Failed tasks sit in Needs you and cannot be dragged; Start is on their card. |
| Done | Refuses every drop. Mark Done stays in a review task's menu. |
| To-do or Needs you | Refuses every drop. |
| Drop here to delete | Appears during a drag without moving the columns. Accepts a To-do or Done task and asks for confirmation. |

Clicking a card selects it with an accent outline. Double-clicking a card opens its detail view: the full title, the repo's name with its folder, the facts from Core (the status and source of a task, the file of a backlog entry), and the complete body, which scrolls and can be selected. Close and Escape dismiss it. A single click still selects, the card's button and drags are unaffected, and while the detail view is open, keys and drops do nothing. The selection survives reloads while the card is still shown and clears when it disappears, including when its older Done group is hidden. While the board has keyboard focus and no sheet or alert is open, the arrow keys move the selection: Up and Down go to the previous or next card of the column and stop at its ends; Left and Right go to the nearest column that has cards, skipping empty ones, keep the same index or take the last card of a shorter column, and stop at the first or last column. With no selection, any arrow selects the first card of the first column that has cards. The selected card scrolls into view. Only the cards shown are reached, so cards in a collapsed older Done group are reached once revealed. Space opens the selected card's detail view, as a double-click does; Return runs its primary action, Delete or Backspace asks to delete an eligible task, and Escape clears the selection or cancels a drag. A drag in progress and an open sheet or alert stop the arrows, Space, Return and Delete. The sidebar and search field take focus away from the board.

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
