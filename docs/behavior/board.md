---
bkf: document
description: "The Board section's four columns (To-do, Working, Needs you, To be merged), the cards that need a live agent window, the merge queue and its standing, folded unit summaries, repository filters and counts, task actions and gestures, refresh rules, and known gaps."
tags: [behavior, board, tasks, backlog]
---

# Board section

The main window's toolbar and View menu switch between Notes and Board. Board defaults to Cmd+2 and Notes to Cmd+1. The shortcuts can be changed in Settings. The menu bar panel's "Open Board" action selects this section and brings the main window forward. The section is remembered across launches. See [usage](/docs/behavior/usage.md) for the panel's actions. The sections share a sidebar and a toolbar Add button. [Settings](/docs/behavior/settings.md) and the [Notes section](/docs/behavior/notes.md) describe the corresponding controls.

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Where a task or backlog entry appears and how units fold | [Columns and cards](#columns-and-cards) |
| Why a card is missing although bkf lists its task | [Live windows](#live-windows) |
| What the To be merged column shows and how cards enter and leave it | [Merge queue](#merge-queue) |
| How to filter cards and read the repository counts and dot | [Sidebar and search](#sidebar-and-search) |
| Which menu and button actions each card offers, and how adding and starting work | [Actions](#actions) |
| Where cards can be dropped and how selection and keys work | [Gestures](#gestures) |
| What the board can read and change | [Boundaries](#boundaries) |
| When external task and backlog changes appear | [Changes made outside the app](#changes-made-outside-the-app) |
| Known gaps | [Known gaps](#known-gaps) |

## Columns and cards

The board has four equal-width columns. Each scrolls independently and shows its name and the number of cards shown in it. Tasks come from `bkf task list` and keep their listing order. A card is shown only while its agent window exists, as [Live windows](#live-windows) describes.

| Column | Cards |
| --- | --- |
| To-do | To-do tasks, then unstarted backlog entries by repository path and file order. |
| Working | Working tasks without an attention reason. An idle Claude session stays here and shows that it is ready for another prompt. |
| Needs you | Working and to-be-merged tasks with an attention reason, failed tasks, and legacy review tasks. A Claude session reported as waiting is shown here. |
| To be merged | To-be-merged tasks without an attention reason. Each card shows its place in the merge queue. |

There is no Done column. A legacy `done` task, which `bkf` no longer writes, shows no card and counts nowhere. A legacy `review` task, also no longer written, is in Needs you, where its window can still be shown. Neither is an error.

A task belongs to the repository that matches its folder. Tasks from an unlisted folder appear in the all-repositories view, labeled with the folder's last component. A missing repository folder contributes no backlog, but its tasks can still appear.

A backlog entry is a third-level heading section in `backlog.md` or `plans/backlog.md`. Its card shows “Backlog” and the file. A task in any status with that entry as its source hides the entry for the same repository, so a started entry appears once.

A unit whose parent is in the listing folds into that parent, even across repository filters. A unit with no listed parent appears by status. A parent card's “Units” line counts its to-do and working units as running, then units in review, then units to be merged, then failed units. It omits zero counts and joins the remaining parts with commas, as in “Units: 2 running, 3 in review.” Legacy done units stay folded and add nothing to the line. The line is not shown on cards in Working. The separate child task count covers non-unit children.

Every card has one layout, in every column: the repository name on top (in the all-repositories view only), then the title in the most prominent style, then the detail lines in the light detail style, then up to three lines of the body in the same light style, then the primary button. Nothing is shown above the title except the repository name. The detail lines, in this order, are: a backlog entry's origin (“Backlog” and its file); a non-default kind; an attention reason and its note; a card in To be merged's standing in the merge queue, as [Merge queue](#merge-queue) describes; the title of a listed parent; the child task count; the Units line; a recorded branch; a recorded task note; and a failed task's exit code. The reason and note are not shown for a waiting-for-input task in Needs you, because the column already says it; other reasons are shown, and “Merge failed” with its note is shown in Needs you. The Units line is not shown in Working. A recorded branch is shown for working, to-be-merged, review, and failed cards, and a recorded task note for review and failed cards.

With an empty repository list in Settings, the board prompts the user to add a repository and hides the columns.

## Live windows

A working, Needs you, or To be merged card is shown only while its agent's tmux window exists. Such a task records the window of its session, so one with no live window is not a card: it is a ghost of a session that has closed. When a window closes, its card leaves every column and the sidebar counts within about a second, although the task file is unchanged; when the window exists again, the card returns. Agentic never changes the task for this.

For Claude sessions, Agentic also polls the supported `claude agents --json --all` command on every visible-board tick. It matches only interactive rows by the full `sessionId` UUID that `bkf` exposes on the task; it never matches by repository path, working directory, window, or transcript. `busy` clears BKF's known hook-generated waiting marks, `waiting` puts a working task in Needs you, and `idle` keeps it in Working with an idle detail line. These are display overlays: BKF's task status, merge state, failed tasks, and attention set for another reason remain authoritative. A missing UUID or row, unknown state, malformed result, or command failure cannot confirm a wait; known hook-generated waiting marks are cleared, and a failed command shows a footer message. The last successful snapshot is not carried through a failed poll. Older task listings can still get the UUID from their sole valid `.sessions` link; ambiguous old links are left unmatched. A current UUID takes precedence over historical links.

Two kinds of card are not subject to the window rule. A to-do has no session yet. A failed task keeps its card and its Start, with or without a window, so a failed launch that never opened a window can still be started from the board.

A window matches by its id and, when the task records a session name, by that name too. An id that tmux reused in another session therefore does not bring a card back. The board reads every window of the tmux server in one read-only call each tick, and only while a listed task records a window. Without tmux installed, no window exists. A failed read shows a footer line, and the board keeps the last read that worked.

One card per window. A window holds one card: when several working, Needs you, or To be merged cards record the same window, only one is shown, the one most recently updated. A live Claude UUID match can replace that winner only when the ordinary newest card is Working; a non-working winner stays selected so Keep Awake's working count remains unchanged. Otherwise a tie goes to the smaller task id. Protected merge cards, failed tasks, and units keep their existing exemptions. The cards are compared by window id: once the window-alive check has passed, a live window id belongs to one session, so the id alone names the window. These cards are exempt from it:

- A to-be-merged card, and a card whose merge failed, is never hidden by this step. Every such card on a window stays, and it hides the other cards on its window, so the owner's queued work is never shown as a stale duplicate and never disappears.
- A failed task keeps its card and is not compared with the others.
- A unit card is not compared with the others; it folds into its parent, or is placed by its own status.
- A to-do has no window and is untouched.

The rule is applied in the same filter as the window-alive check, so the board, its counts, and Keep Awake all see one card per window. Keep Awake therefore counts one working card for a window that several working tasks record.

The same rule decides which working tasks keep the Mac awake in [Keep Awake](/docs/behavior/keep-awake.md), so the two agree.

## Sidebar and search

The sidebar lists repositories whose folders exist, in Settings order. The board starts with all repositories shown. One click selects a repository and filters the cards. Double-clicking anywhere on the list clears that filter, as does removal or disappearance of the selected repository. The sidebar takes keyboard focus when Board is shown.

Each repository row shows a folder symbol, name, and open card count. The count totals To-do, Working, Needs you, and To be merged. The attention dot appears when the repository has a Needs you card. Expanding the row lists each nonempty column with its count in board order, with a dot on Needs you. The column lines cannot be selected. All sidebar counts use the unfiltered cards that are shown and exclude folded units. A repository with no cards shows 0 and has no chevron.

Board and Notes share which repositories are expanded. That state is remembered across launches, and a repository starts expanded the first time it is seen.

The search field filters every column. Every query word must occur in a card's title or body, in any order, ignoring case and accents. A blank query includes every card in scope. The query highlights matching text in the title and body preview and leaves the stored task alone. Board and Notes keep their own queries when switching sections.

## Actions

The primary action appears as a button on the card. The card's other actions are in its context menu, opened with a right click. The menu never repeats the primary button, and a card with no other actions has no context menu. Show Window is offered only for a task with a recorded tmux window, which every card except a to-do and a failed task has, as [Live windows](#live-windows) requires. Add to To be merged is offered on a card in Needs you that has a window, because the owner's message goes into that window: a working task that needs attention, a review task, or a to-be-merged task whose merge failed (it joins the queue again after its fix). It is also offered on an officially idle Claude task in Working, so its finished turn can continue through the merge workflow. Other Working cards cannot enter the queue.

| Card | Primary button | Menu actions |
| --- | --- | --- |
| To-do task | Start | Delete |
| Backlog entry | Start | None |
| Working task | Show Window | None |
| Officially idle Claude task in Working | Show Window | Add to To be merged |
| Working task that needs attention | Show Window | Add to To be merged |
| To-be-merged task | Show Window | Take out of To be merged |
| To-be-merged task whose merge failed | Show Window | Add to To be merged, Take out of To be merged |
| Failed task | Start | Show Window, Delete |
| Review task (legacy) | Show Window | Add to To be merged |
| Done task (legacy) | None | No card, so no actions |

Drops and the Delete key use the full action list of the card, not the menu: a drop on Working starts a to-do or backlog entry, and the trash zone or Delete key deletes a card that offers Delete. The To be merged drop is available to cards whose menu offers Add to To be merged, including officially idle Claude cards in Working. Taking a card out of To be merged stays in its menu.

A card's title is its most prominent line. The repo name on top is secondary text. Every line under the title, the detail lines and the body preview, is the same light detail style, so a card reads the same whichever column it is in.

- **Add To-do** opens from the toolbar Add button. Choose the repository (the selected repository or the first available one by default), enter a title and an optional description, and click Add, or Add and Start, which creates the to-do and opens Start Task on it. Add and Start is the default button. Both buttons, like every sheet's primary button, are disabled and look alike when the title is blank. Add requires a repository and a nonblank title. The title collapses runs of whitespace and is limited to 120 characters. The task is created through `bkf task new` with source `manual`. Add Selection to Board opens the same sheet over Notes with a draft and a note source. [Add Selection to Board](/docs/behavior/notes.md#adding-the-selection-to-the-board) describes the draft and source rules.
- **Delete** asks “Delete task?” with the title before running `bkf task delete`. Cancel leaves the task in place.
- **Add to To be merged** and **Take out of To be merged** enter and leave the merge queue. [Merge queue](#merge-queue) describes what each does.
- **Show Window** looks up the recorded tmux window's panes, selects the matching iTerm tab and window, and brings iTerm forward. A closed tmux window produces “The task's window is closed.”
- **Start** opens Start Task with the card's title as its largest line. The sheet has three parts. **Session** holds the agent (Claude or Codex), model, and effort of the model that opens in the session, and its Role, Implementer or Reviewer. The other part is titled **Review** when the session implements and **Implementation** when it reviews. Its row (Reviewer or Implementer) is Independent or None; Choosing Reviewer for the session switches this row to Independent, since a reviewing session almost always has a separate implementer; Independent shows its own agent, model, and effort, and None means the session does both roles with no separate review. **Mode** is Free, Implement, or Talk only. Claude offers the models `opus`, `sonnet`, and `haiku` and the efforts `low`, `medium`, `high`, `xhigh`, and `max`; it defaults to `opus`. Codex offers `gpt-6-luna` and the efforts `low`, `medium`, `high`, and `xhigh`. Both default to `high`. When the session is Claude, a **Remote Control** toggle (on by default) starts the session with `claude --remote-control`, through `bkf launch --remote-control`; Codex has no such toggle. Implement starts the agent right away (the prompt begins `w:`); Talk only blocks changes (the prompt begins `t:`); Free adds no prefix. The sheet remembers the last mode, session role, Pairing, Remote Control, and each agent of the session and the other model, and for each of them and each agent the last model and effort. A remembered model that is not in its list stays as an extra choice. Invalid values disable Start and show the reason above the buttons. No control but the buttons shows a focus ring when the sheet opens. Start and Cancel are disabled while a start runs.

Starting requires the repository folder to exist. A backlog entry first becomes a task with its heading, body, and backlog source. If the subsequent launch fails, the new To-do stays on the board. A failed task starts again with the same task ID.

The board asks `bkf` for the repository's session name and brings its displayed iTerm window forward when a tmux client already shows the session. It then calls `bkf launch` with the selected agent, model, effort, reviewer, terminal size, and a temporary prompt file. The prompt supplies the mode prefix, title, body, source, and the other role: the other model when the session implements, or the instruction to send the work to it when the session reviews. `--reviewer` is that model's name, "This session" when the session reviews, and omitted when there is no other model. `bkf` manages the worktree and starts the agent. When the session needs a client, Agentic attaches a single iTerm window using the placement in Settings. The next listing decides where the card appears.

Action errors are shown in an alert. The alert for a missing `bkf` explains how to install it. The alert for an iTerm permission problem points to Automation settings. [Repositories](/docs/behavior/repos.md) describes the shared session and permission workflow.

## Gestures

A gesture runs the same action as the card's menu. A dragged copy follows the pointer, and the source card fades. The gesture stays inside the app and puts nothing on the pasteboard. The target under the pointer highlights only when it accepts the card. Releasing over a refused target, outside the board, or pressing Escape during the drag leaves the task alone.

Only cards that have a useful drop action can start a drag. A To-do card can be dropped on Working, which opens Start Task, or on the trash zone, which asks to delete it. A Needs you card whose menu offers Add to To be merged (one with a window: a working task that needs attention, a review task, or a to-be-merged task whose merge failed) can be dropped on To be merged. An officially idle Claude card in Working can also be dropped there, so its finished turn can continue through the merge workflow. Both drops enter the queue exactly as the menu item does. A dragged card stays selectable and keeps its buttons and menu. Busy or unmatched Claude cards in Working cannot enter the queue; failed cards never drag, a Needs you card without a window never drags, and a card in To be merged never drags, so taking a card out of the queue stays in its menu.

| Drop target | Result |
| --- | --- |
| Working | Opens Start Task for a To-do task or backlog entry. Failed tasks sit in Needs you and cannot be dragged; Start is on their card. |
| To be merged | Accepts a Needs you card or officially idle Claude card in Working that its menu can send to the queue: `bkf merge enter`, then the owner's message, as the menu item does. Refuses every other card. |
| To-do or Needs you | Refuses every drop. |
| Drop here to delete | Appears during a drag without moving the columns. Accepts a To-do task and asks for confirmation. |

Clicking a card selects it with an accent outline. Double-clicking a card opens its detail view: the full title, repo name and folder, the facts from Core, and the complete body. A backlog entry has an Edit button. Save writes its `###` heading and body to its source file; Cmd+Return saves and Escape cancels. The writer checks that the entry still has its original heading and body, keeps all text outside that section byte-identical, and atomically replaces the file. If the entry changed or disappeared, the edit is refused and the board can be reloaded. A heading rename is refused if the latest task listing still contains a task sourced from the old entry key, because task sources name the heading. A plain stored To-do task also has Edit; details and refusal behavior are in [Boundaries](#boundaries). Close and Escape dismiss the detail view when it is not editing. A single click still selects, the card's button and drags are unaffected, and while the detail view is open, board keys and drops do nothing. The selection survives reloads while the card is still shown and clears when it disappears, including when its window closes and the card leaves the board. While the board has keyboard focus and no sheet or alert is open, the arrow keys move the selection: Up and Down go to the previous or next card of the column and stop at its ends; Left and Right go to the nearest column that has cards, skipping empty ones, keep the same index or take the last card of a shorter column, and stop at the first or last column. With no selection, any arrow selects the first card of the first column that has cards. The selected card scrolls into view. Space opens the selected card's detail view, as a double-click does; Return runs its primary action, Delete or Backspace asks to delete an eligible task, and Escape clears the selection or cancels a drag. A drag in progress and an open sheet or alert stop the arrows, Space, Return and Delete. The sidebar and search field take focus away from the board.

## Merge queue

The To be merged column shows the tasks that have joined the merge queue `bkf` keeps. Agentic does not decide the queue. It reads `bkf merge status --json`, read only, with each listing that shows a To be merged card, and it shows each card's standing:

- **Your turn to merge** for the entry whose turn it is.
- **Next in the merge queue**, or **N tasks ahead in the merge queue**, for an entry that waits. The count is the entries before it.

A task the queue does not list shows no standing line. The board never merges. The task's agent does the merge, following the git-merge-queue skill.

**Add to To be merged** runs `bkf merge enter --task ID` and then types the owner's message into the task's window with `bkf task send`. Dragging a card whose menu offers it onto the column does the same thing; this includes Needs you cards and officially idle Claude cards in Working. The message names the steps: `bkf merge wait`, merge the target branch into the task's branch, run the repo checks, then `bkf merge verify` and `bkf merge land`, or `bkf merge fail --reason` when a step fails. If `bkf merge enter` fails, its message is shown and nothing is typed. If the typing fails after the task has joined the queue, the alert shows that failure and the task stays in the queue, so the owner must tell the agent another way.

**Take out of To be merged** runs `bkf merge leave --task ID`, then types the owner's message into the task's window with `bkf task send`. The message tells the agent that the owner took the task out of the queue: it stops the merge flow, does not run `bkf merge land` or re-enter the queue, and goes on with its work or waits for instructions. If `bkf merge leave` fails, nothing is typed and the alert shows its message, so the task stays where it was. If the typing fails after the task has left the queue, the alert shows that failure and the task stays out of the queue; the agent then has to be told another way.

A to-be-merged task whose merge failed is in Needs you with the reason and its note, and keeps the same menu. A failed read of the merge queue shows a footer line only while a To be merged card is shown.

## Boundaries

The detail sheet edits backlog entries and plain stored To-do tasks. A stored task is offered Edit only when Core places it in To-do, its kind is `task`, and it has no session or worktree. Saving a task uses `bkf task edit ID --title TEXT --body-file PATH --json`; `bkf` rechecks that it is still a To-do with no session or worktree. If that check refuses the edit, its message is shown and the sheet keeps the typed title and body. Units, handoffs, and tasks in any other column are not editable here. The backlog writer accepts only `backlog.md` and `plans/backlog.md` as regular, non-symlink files, checks the current entry before saving, and uses an atomic write. The board works with the task store through `bkf`, which owns task changes, worktrees, branches, the merge queue, and agent launches. Show Window only selects an existing iTerm tab and window. Repository settings are managed in [Settings](/docs/behavior/settings.md).

## Changes made outside the app

While Board is shown and the window is visible, the board checks the task store generation and reads the available repositories' backlogs once per second, including while another app is active. It asks `bkf` for a new listing when the generation changes, on the first tick, after the watch resumes, and after its own task actions. It reads the merge queue with each such listing that shows a To be merged card. Each tick it also polls Claude's official live status and reads the tmux windows when a listed task records one, so a closed window or turn-state change appears within about a second even though no task file changes. Keep Awake reads the same windows through the same rule. It publishes changes as they arrive. Leaving Board, closing the window, hiding the app, or covering its window stops the watch.

## Known gaps

- Cards keep their derived order. Dragging cannot reorder them or export them to another app or folder. The system decides whether a drag that begins on a card button works or whether a drag over a scrolling column also scrolls it.
- Show Window depends on an iTerm tab displaying the task's tmux window. A failed pane query is reported as a closed window. After a tmux server restart, an old window ID can point to a different window.
- A working task that needs the owner's attention (for example a prompt waiting for input) is in Needs you, but Keep Awake counts it too, as a working task with an open window. The two surfaces count it differently, as they did before this rule.
- Claude's status command is only available when Claude Code is installed on the login `PATH`. Without a matching current UUID row, the Board cannot distinguish an old hook waiting mark from a real current prompt; it clears only BKF's known waiting notes and leaves other attention in place.
- Taking a card out of To be merged is by its menu only. Dragging it back to Working would be a second route into the same action, and it is not offered.
- The merge queue is read with a listing, which runs when the task store's generation changes. A queue change that `bkf` does not record in that generation shows only at the next store change. The standing lines are not checked against a live `bkf` here.
- External changes can take about a second to appear. A listing failure keeps the last successful tasks and shows a footer message. The listing is retried on a store change, resume, or action.
- Unreadable task files are counted in the footer. Their contents and removal are outside the board.
- A backlog edit can be refused after an external change to its heading or body; reload the board to read the new version. A task edit can be refused if its status, session, or worktree changes after the sheet opens; the error is shown and the draft stays in the sheet. The board does not offer editing for non-task kinds such as units and handoffs.
