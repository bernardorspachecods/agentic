---
bkf: document
description: "What the repos mode does: the mode switch, the fixed list of repositories, and the Open Claude action (tmux session, new window or tab in iTerm, Automation permission), with the known gaps."
tags: [behavior, repos, tmux, iterm]
---

# Repos mode

The window has two modes, Notes and Repos. A segmented control at the top of the sidebar switches between them. Notes is the notes window described in [notes.md](/docs/behavior/notes.md). The usage panel behind the menu bar item is described in [usage](/docs/behavior/usage.md).

## Switching modes

- Leaving Notes first saves the pending note text. If that save fails, the switch does not happen and the error is shown, so the text is never held unsaved behind the other mode.
- The notes keep running in the background (polling and autosave) while Repos is shown.
- In Repos mode the note items (new note, delete, and the Format menu) are disabled, and the toolbar's new-note button is not there.

## The list

- The list is a file the user keeps in Application Support (`Agentic/repos.json`). It holds the name and the folder of each repo, and it is never stored with the notes.
- "+" opens the system folder picker for one folder and adds it. A folder already in the list, a path that is not a folder, or a path that does not exist is refused with a message, and the list is not changed.
- "Remove from list" (context menu on a row) removes the repo from the list only. Its folder and its files are never touched, and there is no confirmation because nothing is lost.
- A repo whose folder no longer exists stays in the list, dimmed, with "Folder not found". It cannot be opened until the folder is back.
- A list file that cannot be read is never replaced. The sidebar shows the file's path and the message says it was not changed; the user repairs or removes it by hand.

## Open Claude

The button is on the repo's page, and each repo also has an "Open Claude in <repo>" button in the menu bar panel. Both run the same flow. A button is disabled while the repo's folder is missing and while any launch runs, so a second launch cannot start, from either place.

1. tmux is found in the usual install paths. If none exists, an alert says so and lists the paths searched.
2. The repo gets its own tmux session on the user's default tmux server, created when missing. Otherwise a new window opens in the repo's folder. `claude` is typed into that new window only. A new session takes the size set in [Settings](/docs/behavior/settings.md).
3. If no tmux client displays the session, one new iTerm window opens attached to it, placed where the owner chose in [Settings](/docs/behavior/settings.md) when a position is set. If a client already displays it, nothing else happens: the new tab appears in the window that is already attached.

Nothing is closed, selected, killed or detached, in tmux or in iTerm. Any failure shows the step and tmux's message as an alert: in the main window when the launch started there, or as a native alert when it started in the menu bar panel. The panel alert needs no main window, and the panel has already closed when it appears.

The menu bar panel closes as soon as its "Open Claude in <repo>" or "Open Agentic" action is chosen, as a native menu does. Only the panel's own window is hidden; the menu bar item stays.

## Automation permission

The first time, macOS asks whether Agentic may control iTerm. If the answer is no, the alert says where to allow it: System Settings > Privacy & Security > Automation > Agentic > iTerm.

## Known gaps

- The typed `claude` command depends on the shell being ready and on `claude` being in the PATH of the tmux shell. If the shell is not ready, the command may be lost.
- A rebuilt, ad-hoc-signed app may be asked for the Automation permission again.
- Sessions live on the user's default tmux server; there is no separate socket.
