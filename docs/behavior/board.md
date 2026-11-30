---
bkf: document
description: "The Board section's three columns (To-do, Working, To be merged), the cards that need a live agent window, the merge queue and its standing, folded unit summaries, repository filters and counts, task actions and gestures, refresh rules, and known gaps."
tags: [behavior, board, tasks, backlog]
---

# Board section

The main window's toolbar and View menu switch between Notes and Board. Board defaults to Cmd+2 and Notes to Cmd+1. The shortcuts can be changed in Settings. The menu bar panel's "Open Board" action selects this section and brings the main window forward. The section is remembered across launches. See [usage](/docs/behavior/usage.md) for the panel's actions. The sections share a sidebar and a toolbar Add button. [Settings](/docs/behavior/settings.md) and the [Notes section](/docs/behavior/notes.md) describe the corresponding controls.

## Navigation map

| What you are looking for | Section |
| --- | --- |
| Where a task or backlog entry appears and how units fold | [Columns and cards](#columns-and-cards) |
| How to change a side column's width and reset it | [Resizing the side columns](#resizing-the-side-columns) |
| Why a card is missing although bkf lists its task | [Live windows](#live-windows) |
| What the To be merged column shows and how cards enter and leave it | [Merge queue](#merge-queue) |
| How to filter cards and read the repository counts | [Sidebar and search](#sidebar-and-search) |
| Which menu and button actions each card offers, and how adding and starting work | [Actions](#actions) |
| Which images the sheets show and how to see one larger | [Image thumbnails](#image-thumbnails) |
| Where cards can be dropped and how selection and keys work | [Gestures](#gestures) |
| What the board can read and change | [Boundaries](#boundaries) |
| When external task and backlog changes appear | [Changes made outside the app](#changes-made-outside-the-app) |
| Where the code that showed a waiting Claude session is kept | [Dormant: Claude live status](#dormant-claude-live-status) |
| Known gaps | [Known gaps](#known-gaps) |

## Columns and cards

The board has three columns. To-do and To be merged are side columns of 150 points each by default; the owner can drag the boundary between each side column and Working to change its width, from 120 to 600 points, and the widths are remembered across launches (see [Resizing the side columns](#resizing-the-side-columns)). Working takes the rest of the row, with a minimum of 280 points. When the board is narrower than the row's minimum (the two side widths plus 280 points, plus the two spaces between the columns), the row scrolls horizontally instead of squeezing the columns. The window and sidebar minimum widths do not change. Each column scrolls independently and shows its name and the number of cards shown in it. Tasks come from `bkf task list` and keep their listing order. A card is shown only while its agent window exists, as [Live windows](#live-windows) describes.

| Column | Cards |
| --- | --- |
| To-do | To-do tasks, then unstarted backlog entries by repository path and file order. |
| Working | Working tasks, with or without an attention reason, and legacy review tasks. An attention reason does not move a card. |
| To be merged | To-be-merged tasks, with or without an attention reason, a failed merge included. Each card shows its place in the merge queue. |

In Working, cards flow in a grid: as many per row as fit with a minimum card width of 420 points. A wide window shows two or more side by side, and a narrow one shows one card per row. The To-do and To be merged columns keep a single vertical list. Selection, keyboard movement, the context menu, the primary button, and drops work the same in the grid.

There is no Done column and no column for attention. A failed task, an `ended` task (a working task whose session ended without landing) and a legacy `done` task, which `bkf` no longer writes, show no card and count nowhere. A legacy `review` task, also no longer written, is in Working, where its window can still be shown. None of these is an error.

A task belongs to the repository that matches its folder. Tasks from an unlisted folder appear in the all-repositories view, labeled with the folder's last component. A missing repository folder contributes no backlog, but its tasks can still appear.

A backlog entry is a third-level heading section in `backlog.md` or `plans/backlog.md`. Its card shows “Backlog” and the file. A task in any status with that entry as its source hides the entry for the same repository, so a started entry appears once.

A unit whose parent is in the listing folds into that parent, even across repository filters. A unit with no listed parent appears by status. A parent card's “Units” line counts its to-do and working units as running, then units in review, then units to be merged, then failed units. It omits zero counts and joins the remaining parts with commas, as in “Units: 2 running, 3 in review.” Legacy done units stay folded and add nothing to the line. The line is not shown on cards in Working. The separate child task count covers non-unit children.

Every card has one layout, in every column: the repository name on top (in the all-repositories view only), then the title in the most prominent style, then the detail lines in the light detail style, then up to three lines of the body in the same light style, then, on a Working card only, the terminal preview described in [Terminal preview](#terminal-preview), then the primary button. Nothing is shown above the title except the repository name. The detail lines, in this order, are: a backlog entry's origin (“Backlog” and its file); a non-default kind; the attention reason and its note, but only for a failed merge, which shows “Merge failed” and its note; a card in To be merged's standing in the merge queue, as [Merge queue](#merge-queue) describes; the title of a listed parent; the child task count; the Units line; a recorded branch; and a recorded task note. Every other attention reason is not shown. The Units line is not shown in Working. A recorded branch is shown for working, to-be-merged, and review cards, and a recorded task note for review cards.

With an empty repository list in Settings, the board prompts the user to add a repository and hides the columns.

## Resizing the side columns

Each boundary between a side column and Working is a thin drag area in the space between the columns, the full height of the columns, with the left-right resize cursor. While the pointer is on a boundary or a drag is on, a line 2 points wide in the separator color runs down its center, so the owner sees where to drag; at rest nothing is drawn. Dragging the boundary between To-do and Working changes To-do's width, and dragging the boundary between Working and To be merged changes To be merged's width (dragging it left widens it). The width follows the pointer while the drag is on and is saved when it ends. Each width stays between 120 and 600 points, and Working never goes below its 280-point minimum: a wider side column makes the row scroll. Card drags, clicks and the scrolling of a column are not affected by the drag areas. The default and the range are defined in `BoardColumnWidths` (`Sources/AgenticCore/BoardColumnWidths.swift`), and a missing or invalid stored value gives the default. A side column with no dragged width takes its reset width, which the owner sets on the Board tab of Settings (150 points by default), and Reset Column Widths removes the dragged widths so the columns show their reset widths at once. [Settings](/docs/behavior/settings.md) describes the tab. The precedence for each side is: a valid dragged width, else a valid reset width, else the default; every width is clamped. Resizing the sidebar, the window or the card grid is not offered.

## Live windows

A working or To be merged card is shown only while its agent's tmux window exists. Such a task records the window of its session, so one with no live window is not a card: it is a ghost of a session that has closed. When a window closes, its card leaves every column and the sidebar counts within about a second, although the task file is unchanged; when the window exists again, the card returns. Agentic never changes the task for this.

A to-do has no session yet, so the window rule does not apply to it. A failed task shows no card, with or without a window.

A window matches by its id and, when the task records a session name, by that name too. An id that tmux reused in another session therefore does not bring a card back. The board reads every window of the tmux server in one read-only call each tick, and only while a listed task records a window. Without tmux installed, no window exists. A failed read shows a footer line, and the board keeps the last read that worked.

One card per window. A window holds one card: when several working or To be merged cards record the same window, only one is shown, the one most recently updated. A tie goes to the smaller task id. Protected merge cards and units keep their existing exemptions. The cards are compared by window id: once the window-alive check has passed, a live window id belongs to one session, so the id alone names the window. These cards are exempt from it:

- A to-be-merged card, and a card whose merge failed, is never hidden by this step. Every such card on a window stays, and it hides the other cards on its window, so the owner's queued work is never shown as a stale duplicate and never disappears.
- A unit card is not compared with the others; it folds into its parent, or is placed by its own status.
- A to-do has no window and is untouched.

The rule is applied in the same filter as the window-alive check, so the board, its counts, and Keep Awake all see one card per window. Keep Awake therefore counts one working card for a window that several working tasks record.

The same rule decides which working tasks keep the Mac awake in [Keep Awake](/docs/behavior/keep-awake.md), so the two agree.

## Sidebar and search

The sidebar lists repositories whose folders exist, in Settings order. The board starts with all repositories shown. One click selects a repository and filters the cards. Double-clicking anywhere on the list clears that filter, as does removal or disappearance of the selected repository. The sidebar takes keyboard focus when Board is shown.

Each repository row shows a folder symbol, name, and open card count. The count totals To-do, Working, and To be merged. Expanding the row lists each nonempty column with its count in board order. The column lines cannot be selected. All sidebar counts use the unfiltered cards that are shown and exclude folded units. A repository with no cards shows 0 and has no chevron.

Board and Notes share which repositories are expanded. That state is remembered across launches, and a repository starts expanded the first time it is seen.

The search field filters every column. Every query word must occur in a card's title or body, in any order, ignoring case and accents. A blank query includes every card in scope. The query highlights matching text in the title and body preview and leaves the stored task alone. Board and Notes keep their own queries when switching sections.

## Actions

The primary action appears as a button on the card. The card's other actions are in its context menu, opened with a right click. The menu never repeats the primary button, and a card with no other actions has no context menu. Show Window is offered only for a task with a recorded tmux window, which every card except a to-do and a failed task has, as [Live windows](#live-windows) requires. Add to To be merged is offered on a Working card that has a window, because the owner's message goes into that window: a working task, a working task that needs attention, or a legacy review task. It is also offered on a to-be-merged task whose merge failed (it joins the queue again after its fix). No other card offers it.

| Card | Primary button | Menu actions |
| --- | --- | --- |
| To-do task | Start | Delete |
| Backlog entry | Start | None |
| Working task with a window | Show Window | Add to To be merged |
| Working task without a window | None | None |
| Working task that needs attention, with a window | Show Window | Add to To be merged |
| To-be-merged task | Show Window | Take out of To be merged |
| To-be-merged task whose merge failed | Show Window | Add to To be merged, Take out of To be merged |
| Review task (legacy), with a window | Show Window | Add to To be merged |
| Failed task | None | No card, so no actions |
| Done task (legacy) | None | No card, so no actions |
| Ended task | None | No card, so no actions |

Drops and the Delete key use the full action list of the card, not the menu: a drop on Working starts a to-do or backlog entry, and the trash zone or Delete key deletes a card that offers Delete. The To be merged drop is available to the cards whose menu offers Add to To be merged. Taking a card out of To be merged stays in its menu.

A card's title is its most prominent line. The repo name on top is secondary text. Every line under the title, the detail lines and the body preview, is the same light detail style, so a card reads the same whichever column it is in.

- **Add To-do** opens from the toolbar Add button as a sheet of the main window, and from the menu bar panel's "New Task…" action as a floating panel that does not bring the main window forward ([usage](/docs/behavior/usage.md)). The panel holds the same form, with the same width, fields and buttons. It closes only on Cancel, on Escape, after a successful Add or Start, and after the OK of an error that waits in it. Clicking another window leaves it open with its form and text as they are; it drops below that window, and floats again when it is clicked or "New Task…" is chosen again. It is not closed while a start runs. In the panel, every message of the form shows inside the panel with an OK, and the main window does not repeat it. The sheet has one heading, "Add To-do", and one grouped form: its first section holds the **Add** or **Start** choice (a segmented control), the repository, and, for Add only, the title; then, for Start, the same start options as Start Task (Session, the Review or Implementation part, Mode, and the Remote Control toggle for Claude); and last the **Description**, a multi-line field. With Start chosen the heading reads "Start Task" and the sheet has no title field. The choice opens on the one used last, and on Start the first time. The one primary button is named for the choice. **Add** needs a repository and a nonblank title, and creates the to-do; the title collapses runs of whitespace and is limited to 120 characters. **Start** needs a repository, a description whose first line has text, and start options that can start; the to-do's title is that first line (the rule Add Selection to Board uses, with Markdown markers removed), and its body is the whole description. A required field says so inside the field, as its placeholder: the title shows "Required" with Add, and the description shows "Required" with Start, until text is typed. The problem line above the buttons shows only the start options' reason, which belongs to no single field. **Start** creates the to-do through `bkf task new` and launches it at once through the same launch as Start Task, without opening Start Task, and with no extra text. The sheet stays open with its controls disabled until the start ends, then closes. If the creation fails, the form stays open and the error shows: as the board's alert from the sheet, inside the panel from the panel. If the creation succeeds and the launch fails, the sheet closes and the error shows as the board's alert; the panel stays open with the error until its OK, then closes. The to-do stays in "To-do" either way. Cancel changes nothing and is disabled while a start runs. The choice is remembered when the owner adds or starts. Both choices use the Start Task width, so the sheet does not change width when the choice changes. The task is created through `bkf task new` with source `manual`. Add Selection to Board, and Add to Board… or Start Task… from a selection's right-click menu, opens the same sheet over Notes with a draft and a note or Daily source, which fill the repository, the title, and the description; with Start the title is unused, and the menu item opens the sheet on its own choice. [Add Selection to Board](/docs/behavior/notes.md#adding-the-selection-to-the-board) describes the draft and source rules.
- **Delete** asks “Delete task?” with the title before running `bkf task delete`. Cancel leaves the task in place.
- **Add to To be merged** and **Take out of To be merged** enter and leave the merge queue. [Merge queue](#merge-queue) describes what each does.
- **Show Window** looks up the recorded tmux window's panes, selects the matching iTerm tab and window, and brings iTerm forward. A closed tmux window produces “The task's window is closed.”
- **Start** opens Start Task with the card's title as its largest line. The sheet has its start options in one grouped form, followed by an **Additional text** section: a multi-line field that starts empty. Its text is added to the prompt the session receives, after the to-do's body, and is never stored in the task; the Add To-do sheet's Start passes none. Images referenced in the to-do's body or in the additional text (Markdown image references, relative paths resolved against the task's folder) are listed in the prompt as absolute file paths for the agent to open, and a missing file is left out. The sheet shows these same images as a row of thumbnails under its additional text; see [Image thumbnails](#image-thumbnails). The start options have three parts. **Session** holds the agent (Claude or Codex, and only the agents turned on in [Settings](/docs/behavior/settings.md#the-models-tab); with one on, the choice is hidden), model, and effort of the model that opens in the session, and its Role, Implementer or Reviewer. The other part is titled **Review** when the session implements and **Implementation** when it reviews. Its row (Reviewer or Implementer) is Independent or None; Choosing Reviewer for the session switches this row to Independent, since a reviewing session almost always has a separate implementer; Independent shows its own agent, model, and effort, and None means the session does both roles with no separate review. **Mode** is Free, Implement, or Talk only. Claude offers the models `opus`, `sonnet`, and `haiku` and the efforts `low`, `medium`, `high`, `xhigh`, and `max`; it defaults to `opus`. Codex offers `gpt-6-luna` and the efforts `low`, `medium`, `high`, and `xhigh`. Both default to `high`. When the session is Claude, a **Remote Control** toggle (on by default) starts the session with `claude --remote-control`, through `bkf launch --remote-control`; Codex has no such toggle. Implement starts the agent right away (the prompt begins `w:`); Talk only blocks changes (the prompt begins `t:`); Free adds no prefix. The sheet remembers the last mode, session role, Pairing, Remote Control, and each agent of the session and the other model, and for each of them and each agent the last model and effort. A remembered model that is not in its list stays as an extra choice. Invalid values disable Start and show the reason above the buttons. No control but the buttons shows a focus ring when the sheet opens. Start and Cancel are disabled while a start runs.

Starting requires the repository folder to exist. A backlog entry first becomes a task with its heading, body, and backlog source. If the subsequent launch fails, the new To-do stays on the board. A failed task starts again with the same task ID.

The board asks `bkf` for the repository's session name and brings its displayed iTerm window forward when a tmux client already shows the session. It then calls `bkf launch` with the selected agent, model, effort, reviewer, terminal size, and a temporary prompt file. The prompt supplies the mode prefix, title, body, extra text, image paths, and the other role: the other model when the session implements, or the instruction to send the work to it when the session reviews. `--reviewer` is that model's name, "This session" when the session reviews, and omitted when there is no other model. `bkf` manages the worktree and starts the agent. When the session needs a client, Agentic attaches a single iTerm window using the placement in Settings. The next listing decides where the card appears.

Action errors are shown in an alert. The alert for a missing `bkf` explains how to install it. The alert for an iTerm permission problem points to Automation settings. [Repositories](/docs/behavior/repos.md) describes the shared session and permission workflow.

## Image thumbnails

- The Add To-do sheet shows the images its description refers to as a row of thumbnails under the description, and the Start Task sheet shows the images of the task's body and its additional text under the additional text. They are the images the prompt will list: relative references are resolved against the chosen repository (Add To-do follows the repository picker and the typing) or the task's folder, and only files that exist are shown. With no image the row is absent.
- The thumbnails are about 56 points high, in a horizontal row that scrolls when it is wider than the sheet. Each is read when it appears, so a large file does not hold up the sheet. Pressing a thumbnail opens its image in a popover, up to about 480 points wide with its aspect kept. The sheets do not edit images, and no image can be dropped into a sheet. An image can be pasted into the Add To-do sheet's Description (as a sheet and in the New Task panel) and into the Start Task sheet's Additional text, as in a note: a file copied in Finder, or a screenshot on the clipboard, is saved into the repository's `.notes-assets/` folder, the same folder notes use, and inserted at the caret as `![](<absolute path>)`. The reference is absolute, so the prompt and the thumbnails find the file from any folder. The Add To-do sheet saves into the repository chosen in the sheet, and with none chosen the paste is text; Start Task saves into the to-do's repository. Any other paste, including an image copied from a web page, pastes as text. If saving fails, "Could not save the image." shows in the sheet's message and nothing is inserted.

## Gestures

A gesture runs the same action as the card's menu. A dragged copy follows the pointer, and the source card fades. The gesture stays inside the app and puts nothing on the pasteboard. The target under the pointer highlights only when it accepts the card. Releasing over a refused target, outside the board, or pressing Escape during the drag leaves the task alone.

Only cards that have a useful drop action can start a drag. A To-do card can be dropped on Working, which opens Start Task, or on the trash zone, which asks to delete it. A Working card whose menu offers Add to To be merged (one with a window) can be dropped on To be merged, and the drop asks the card's session to merge, exactly as the menu item does; the card moves only when the session enters the queue. A dragged card stays selectable and keeps its buttons and menu. Working cards without a window, failed cards, and cards in To be merged never drag, so taking a card out of the queue stays in its menu.

| Drop target | Result |
| --- | --- |
| Working | Opens Start Task for a To-do task or backlog entry. |
| To be merged | Accepts a Working card whose menu can ask for the merge: the owner's message is typed into its window, as the menu item does; the card moves when its session enters the queue. Refuses every other card. |
| To-do | Refuses every drop. |
| Drop here to delete | Appears during a drag without moving the columns. Accepts a To-do task and asks for confirmation. |

Clicking a card selects it with an accent outline. Double-clicking a card opens its detail view: the full title, repo name and folder, the facts from Core, and the complete body. A backlog entry has an Edit button. Save writes its `###` heading and body to its source file; Cmd+Return saves and Escape cancels. The writer checks that the entry still has its original heading and body, keeps all text outside that section byte-identical, and atomically replaces the file. If the entry changed or disappeared, the edit is refused and the board can be reloaded. A heading rename is refused if the latest task listing still contains a task sourced from the old entry key, because task sources name the heading. A plain stored To-do task also has Edit; details and refusal behavior are in [Boundaries](#boundaries). Close and Escape dismiss the detail view when it is not editing. A single click still selects, the card's button and drags are unaffected, and while the detail view is open, board keys and drops do nothing. The selection survives reloads while the card is still shown and clears when it disappears, including when its window closes and the card leaves the board. While the board has keyboard focus and no sheet or alert is open, the arrow keys move the selection: Up and Down go to the previous or next card of the column and stop at its ends; Left and Right go to the nearest column that has cards, skipping empty ones, keep the same index or take the last card of a shorter column, and stop at the first or last column. With no selection, any arrow selects the first card of the first column that has cards. The selected card scrolls into view. Space opens the selected card's detail view, as a double-click does; Return runs its primary action, Delete or Backspace asks to delete an eligible task, and Escape clears the selection or cancels a drag. A drag in progress and an open sheet or alert stop the arrows, Space, Return and Delete. The sidebar and search field take focus away from the board.

## Merge queue

The To be merged column shows the tasks that have joined the merge queue `bkf` keeps. Agentic does not decide the queue. It reads `bkf merge status --json`, read only, with each listing that shows a To be merged card, and it shows each card's standing:

- **Your turn to merge** for the entry whose turn it is.
- **Next in the merge queue**, or **N tasks ahead in the merge queue**, for an entry that waits. The count is the entries before it.

A task the queue does not list shows no standing line. The board never merges. The task's agent does the merge, following the git-merge-queue skill.

**Add to To be merged** does not enter the queue. It types the owner's request into the task's window with `bkf task send`, and the session enters the queue itself. Dragging a card whose menu offers it onto the column does the same thing; this includes every Working card whose menu offers it. The card stays in its column until the session runs `bkf merge enter` from its own worktree and the next listing shows it in To be merged. The request names the steps: commit, `bkf merge enter` from the worktree, `bkf merge wait`, merge the target branch into the task's branch, run the repo checks, then `bkf merge verify` and `bkf merge land`, or `bkf merge fail --reason` when a step fails. If the typing fails, the alert shows its message and nothing is queued. Nothing is shown when a session does not act on the request; the owner must check its window.

**Take out of To be merged** runs `bkf merge leave --task ID`, then types the owner's message into the task's window with `bkf task send`. The message tells the agent that the owner took the task out of the queue: it stops the merge flow, does not run `bkf merge land` or re-enter the queue, and goes on with its work or waits for instructions. If `bkf merge leave` fails, nothing is typed and the alert shows its message, so the task stays where it was. If the typing fails after the task has left the queue, the alert shows that failure and the task stays out of the queue; the agent then has to be told another way.

A to-be-merged task whose merge failed stays in To be merged with the reason and its note, and keeps the same menu. A failed read of the merge queue shows a footer line only while a To be merged card is shown.

## Boundaries

The detail sheet edits backlog entries and plain stored To-do tasks. A stored task is offered Edit only when Core places it in To-do, its kind is `task`, and it has no session or worktree. Saving a task uses `bkf task edit ID --title TEXT --body-file PATH --json`; `bkf` rechecks that it is still a To-do with no session or worktree. If that check refuses the edit, its message is shown and the sheet keeps the typed title and body. Units, handoffs, and tasks in any other column are not editable here. The backlog writer accepts only `backlog.md` and `plans/backlog.md` as regular, non-symlink files, checks the current entry before saving, and uses an atomic write. The board works with the task store through `bkf`, which owns task changes, worktrees, branches, the merge queue, and agent launches. Show Window only selects an existing iTerm tab and window. Repository settings are managed in [Settings](/docs/behavior/settings.md).

## Changes made outside the app

While Board is shown and the window is visible, the board checks the task store generation and reads the available repositories' backlogs once per second, including while another app is active. It asks `bkf` for a new listing when the generation changes, on the first tick, after the watch resumes, and after its own task actions. It reads the merge queue with each such listing that shows a To be merged card. Each tick it also reads the tmux windows when a listed task records one, so a closed window or turn-state change appears within about a second even though no task file changes. Keep Awake reads the same windows through the same rule. It publishes changes as they arrive. Leaving Board, closing the window, hiding the app, or covering its window stops the watch.

While Board is watching, the active pane of each Working card whose task records a window is captured every 5 seconds with `tmux capture-pane -p` (plain text, with `display-message` for the width). The capture is read only: nothing is selected, resized or typed. Only Working cards are captured, the first capture happens at once, and a failed capture shows as Preview unavailable. The capture stops with the watch.

### Terminal preview

A Working card shows the last 20 lines of its session's pane that hold text, cut above Claude Code's input box: the box's top rule line and everything under it are left out, so the preview ends with the output above the box. The cut applies only when the line above the last `❯` prompt line is a horizontal rule (at least ten `─`, with no box-drawing corners, tees, crosses or verticals), so a table border or a Codex or shell pane keeps all its text. In a monospaced font on a subtle block with rounded corners. Each pane line is one text line, and lines never wrap. The font size is chosen so that the pane's full width in columns fits the card's width: a monospaced glyph is taken as 0.6 of the font size wide, and the size stays between 6 and 11 points. The block has a fixed height for 20 lines at that size, so cards in a row line up and a refresh does not move the board. Until the first capture of a card's pane, the block is empty at the same height. When the capture fails, the block shows Preview unavailable in the light detail style. The text can be selected; a click outside the selected text still selects the card. The preview is plain text with no colors.

A preview refreshes with the watch, as above. The fixed height follows the font size, so it changes only when the card's width or the pane's width changes, not with each refresh. Before the first capture the font size is the smallest, so the empty block can be shorter than a block with a capture of a wide pane; the block then grows once to fit.

## Dormant: Claude live status

The board used to poll Claude Code's `claude agents --json --all` on every tick, to show a Claude session that was waiting for input in a Needs you column and one that was idle in Working. The Needs you column was removed, so the board no longer polls that command and no longer shows either state. The reasons: the match between a session and its task was unreliable, and Remote Control already notifies the owner when a session waits. The code is kept, compiled and tested, but unused by the app: `Sources/AgenticCore/ClaudeSessionStatus.swift` (the command's parser and executable search), `Sources/AgenticCore/ClaudeBoardOverlay.swift` (the overlay on task copies), and their checks in `Sources/AgenticFoundationRunner/ClaudeSessionChecks.swift`. To resume it, the app would read the status again in `BoardModel`, pass it to the overlay, and show it on the card.

## Known gaps

- Cards keep their derived order. Dragging cannot reorder them or export them to another app or folder. The system decides whether a drag that begins on a card button works or whether a drag over a scrolling column also scrolls it.
- Show Window depends on an iTerm tab displaying the task's tmux window. A failed pane query is reported as a closed window. After a tmux server restart, an old window ID can point to a different window.
- The drag areas are checked by hand only: the live width, the cursor and that a card drag is not taken by them. The widths and their rules are checked by the runner.
- A drop or menu choice of Add to To be merged leaves the card in Working until its session enters the queue. Nothing else on the board changes, so a session that never runs `bkf merge enter` looks the same as before the request.
- Taking a card out of To be merged is by its menu only. Dragging it back to Working would be a second route into the same action, and it is not offered.
- The terminal preview has no colors, no ANSI styling, and no scrollback. It shows only the visible screen of the pane, not the history. It has no refresh button and no larger view, and it sends no input to the session.
- The merge queue is read with a listing, which runs when the task store's generation changes. A queue change that `bkf` does not record in that generation shows only at the next store change. The standing lines are not checked against a live `bkf` here.
- External changes can take about a second to appear. A listing failure keeps the last successful tasks and shows a footer message. The listing is retried on a store change, resume, or action.
- A session started in a worktree may ask permission to read an image that is outside its folder.
- Unreadable task files are counted in the footer. Their contents and removal are outside the board.
- A backlog edit can be refused after an external change to its heading or body; reload the board to read the new version. A task edit can be refused if its status, session, or worktree changes after the sheet opens; the error is shown and the draft stays in the sheet. The board does not offer editing for non-task kinds such as units and handoffs.
