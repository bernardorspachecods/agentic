---
bkf: document
description: "What the repos mode does: the mode switch, the fixed list of repositories, and the Abrir Claude action (tmux session, new window or tab in iTerm, Automation permission), with the known gaps."
tags: [behavior, repos, tmux, iterm]
---

# Repos mode

The window has two modes, Notas and Repos. A segmented control at the top of the sidebar switches between them. Notas is the notes window described in [notes.md](/docs/behavior/notes.md). The usage footer at the bottom of the sidebar, shown in both modes, is described in [usage](/docs/behavior/usage.md).

## Switching modes

- Leaving Notas first saves the pending note text. If that save fails, the switch does not happen and the error is shown, so the text is never left unsaved behind the other mode.
- The notes keep running in the background (polling and autosave) while Repos is shown.
- In Repos mode the note items (new note, delete, and the Formatar menu) are disabled, and the toolbar's new-note button is not there.

## The list

- The list is a file the user keeps in Application Support (`Agentic/repos.json`). It holds the name and the folder of each repo, and it is never stored with the notes.
- "+" opens the system folder picker for one folder and adds it. A folder already in the list, a path that is not a folder, or a path that does not exist is refused with a message, and the list is not changed.
- "Remover da lista" (context menu on a row) removes the repo from the list only. Its folder and its files are never touched, and there is no confirmation because nothing is lost.
- A repo whose folder no longer exists stays in the list, dimmed, with "Pasta não encontrada". It cannot be opened until the folder is back.
- A list file that cannot be read is never replaced. The sidebar shows the file's path and the message says it was left as it was; the user repairs or removes it by hand.

## Abrir Claude

The button is on the repo's page. It is disabled while the repo's folder is missing and while a launch runs, so a second launch cannot start.

1. tmux is found in the usual install paths. If none exists, an alert says so and lists the paths searched.
2. The repo gets its own tmux session on the user's default tmux server, created when missing. Otherwise a new window opens in the repo's folder. `claude` is typed into that new window only.
3. If no tmux client displays the session, one new iTerm window opens attached to it. If a client already displays it, nothing else happens: the new tab appears in the window that is already attached.

Nothing is closed, selected, killed or detached, in tmux or in iTerm. Any failure shows an alert with the step and tmux's message.

## Automation permission

The first time, macOS asks whether Agentic may control iTerm. If the answer is no, the alert says where to allow it: Definições do Sistema > Privacidade e Segurança > Automação > Agentic > iTerm.

## Known gaps

- The typed `claude` command depends on the shell being ready and on `claude` being in the PATH of the tmux shell. If the shell is not ready, the command may be lost.
- A rebuilt, ad-hoc-signed app may be asked for the Automation permission again.
- Sessions live on the user's default tmux server; there is no separate socket.
