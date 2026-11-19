---
bkf: document
description: "What repositories do: the list kept in Settings, the Open Claude action from the menu bar panel (tmux session, new window or tab in iTerm, Automation permission), with the known gaps."
tags: [behavior, repos, tmux, iterm]
---

# Repositories

Repositories are used only from the menu bar panel and managed only in the Settings window. The main window is the notes window described in [notes.md](/docs/behavior/notes.md). The panel is described in [usage](/docs/behavior/usage.md).

## The list

- The list is a file the user keeps in Application Support (`Agentic/repos.json`). It holds the name and the folder of each repo, and it is never stored with the notes.
- It is managed in the **Repositories** tab of [Settings](/docs/behavior/settings.md#the-repositories-tab). "+" opens the system folder picker for one folder and adds it. A folder already in the list, a path that is not a folder, or a path that does not exist is refused with a message, and the list is not changed.
- Removing a repo (the "-" button or "Remove from list" in the row's context menu) removes it from the list only. Its folder and its files are never touched, and there is no confirmation because nothing is lost.
- A repo whose folder no longer exists stays in the list, dimmed, with "Folder not found". It cannot be opened until the folder is back.
- A list file that cannot be read is never replaced. The tab shows the file's path and says it was not changed; the user repairs or removes it by hand.

## Open Claude

Each repo in the list has one row in the menu bar panel, under the "Open Claude" header, labeled with the repo's name. With no repos the panel says to add them in Settings. A row is disabled while the repo's folder is missing and while any launch runs, so a second launch cannot start.

1. tmux is found in the usual install paths. If none exists, an alert says so and lists the paths searched.
2. The repo gets its own tmux session on the user's default tmux server, created when missing. Otherwise a new window opens in the repo's folder. `claude` is typed into that new window only. A new session takes the size set in [Settings](/docs/behavior/settings.md).
3. If no tmux client displays the session, one new iTerm window opens attached to it, placed where the owner chose in [Settings](/docs/behavior/settings.md) when a position is set. If a client already displays it, nothing else happens: the new tab appears in the window that is already attached.

Nothing is closed, selected, killed or detached, in tmux or in iTerm. Any failure shows the step and tmux's message as a native alert, which needs no main window; the panel has already closed when it appears.

The menu bar panel closes as soon as a repo row or "Open Agentic" is chosen, as a native menu does. Only the panel's own window is hidden; the menu bar item stays.

## Automation permission

The first time, macOS asks whether Agentic may control iTerm. If the answer is no, the alert says where to allow it: System Settings > Privacy & Security > Automation > Agentic > iTerm.

## Known gaps

- The typed `claude` command depends on the shell being ready and on `claude` being in the PATH of the tmux shell. If the shell is not ready, the command may be lost.
- A rebuilt, ad-hoc-signed app may be asked for the Automation permission again.
- Sessions live on the user's default tmux server; there is no separate socket.
