---
bkf: document
description: "What repositories do: the list kept in Settings, the menu bar panel's repo rows, with Open Claude's session (tmux session, new window or tab in iTerm, Automation permission), with the known gaps."
tags: [behavior, repos, tmux, iterm]
---

# Repositories

Repositories are opened only from the menu bar panel and managed only in the Settings window. The main window has a Notes section, described in [notes.md](/docs/behavior/notes.md), which shows the notes found in the root of each repo in the list, and a Board section, described in [board.md](/docs/behavior/board.md). The panel is described in [usage](/docs/behavior/usage.md); its "Open Board" and "Open Notes" actions select the corresponding section and bring the main window forward. Its "Arrange tmux Windows" action places the iTerm windows that show a tmux session in a grid on the screen under the pointer, as [Window grid](/docs/behavior/window-grid.md) describes.

## The list

- The list is a file the user keeps in Application Support (`Agentic/repos.json`). It holds the name and the folder of each repo, and it is never stored with the notes.
- It is managed in the **Repositories** tab of [Settings](/docs/behavior/settings.md#the-repositories-tab). "Add Repository…" opens the system folder picker for one folder and adds it. A folder already in the list, a path that is not a folder, or a path that does not exist is refused with a message, and the list is not changed.
- The order is alphabetical, by name, and the same everywhere repos appear: the Settings list, the repo rows of the menu bar panel and the notes sidebar. Case and accents are ignored and digits count as numbers ("repo2" before "repo10"); two repos with the same name go by path. The file keeps no order of its own: a new or renamed repo takes its place by name, and a hand-edited file is read sorted. `Repo.sorted` is the one rule and `RepoStore.list()` applies it, so no view sorts.
- Removing a repo (the minus button of its row or "Remove from list" in the row's context menu) removes it from the list only. Its folder and its files are never touched, and there is no confirmation because nothing is lost.
- A repo whose folder no longer exists stays in the list, dimmed, with "Folder not found". It cannot be opened until the folder is back.
- A list file that cannot be read is never replaced. The tab shows the file's path and says it was not changed; the user repairs or removes it by hand.

## Open Claude

While the menu bar action is Open Claude (chosen in [Settings](/docs/behavior/settings.md#the-repositories-tab)), each repo in the list has one row in the menu bar panel, under the "Open Claude" header, labeled with the repo's name, and the row opens the repo's session. The other two actions use the same rows under their own headers, as [usage](/docs/behavior/usage.md) describes. With no repos the panel says to add them in Settings. The Open Claude row is disabled while the repo's folder is missing and while any launch runs, so a second launch cannot start.

The New To-do form's Claude choice, whose button is **Open**, opens the same session, with no task, in the folder its repository names: a repo of the list, or a folder picked through Other…. It uses the launch and the steps below, and a launch from either place refuses a second one while it runs. The rules of the form are in [board.md](/docs/behavior/board.md).

1. `bkf` names the repo's tmux session (`bkf launch --session-name --dir <folder>`). If `bkf` is not installed, an alert says how to install it; any other `bkf` failure shows its message in the same alert.
2. If that session already exists and a tmux client displays it, Agentic first brings that session's iTerm window forward: it activates iTerm and selects that window (finding it by the tmux panes it shows), then waits a quarter of a second. This is what makes the new window below join the repo's own window as a tab: iTerm adds a new tmux window to the selected window, and only while iTerm is the active app. When the window cannot be found or selected, or iTerm is not running, this step is skipped silently and the launch goes on.
3. `bkf launch claude --dir <folder> --no-task` starts `claude` in a new window of the repo's session, creating the session when it is missing. The terminal size set in [Settings](/docs/behavior/settings.md) is passed along; it applies only where a session is created.
4. If no tmux client displays the session, one new iTerm window opens attached to it, placed where the owner chose in [Settings](/docs/behavior/settings.md) when a position is set. If a client already displays it, nothing else happens: the new tab appears in the window that step 2 brought forward.

The only things selected or activated are iTerm and the one window that displays the repo's session, and only when that session was already displayed (step 2). Nothing is closed, killed, detached or moved, in tmux or in iTerm, and no other window is selected. Any failure of the launch shows the step and its message as a native alert, which needs no main window; the panel has already closed when it appears. A failure of step 2 never shows anything and never stops the launch.

The menu bar panel closes as soon as a repo row is chosen, as a native menu does. Only the panel's own window is hidden; the menu bar item stays.

## Automation permission

The first time, macOS asks whether Agentic may control iTerm. If the answer is no, the alert says where to allow it: System Settings > Privacy & Security > Automation > Agentic > iTerm.

## Known gaps

- The launch depends on `bkf` being installed and on it finding `tmux` and `claude` on the login PATH. The app does not install `bkf`.
- A rebuilt app keeps its permissions when it is signed with a stable certificate, which `scripts/build-app.sh` does when the Mac has an "Apple Development" certificate. Signed ad-hoc (no certificate), it may be asked for the Automation permission again after each rebuild.
- Sessions live on the user's default tmux server; there is no separate socket.
- The new tab joins the repo's window only if iTerm's preference "tmux windows open as tabs in the existing window" is on; Agentic does not set it.
- The quarter-second wait after selecting the window is a margin measured by hand (it worked with no wait, also from another app): if iTerm is slow to take the selection, the new tmux window may still open as a separate window.
- The window is found only when iTerm displays the session. A session displayed by another tmux client is not found (and iTerm is not started for it); the launch then behaves as before and the tab may open elsewhere.
- If the owner's windows of one session are spread over several iTerm windows, the first iTerm window that shows one of its panes is used.
