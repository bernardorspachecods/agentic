<div align="center">
  <img src="Resources/Icons/AppIcon.svg" width="104" alt="Agentic">
  <h1>Agentic</h1>
  <p>A macOS app for working with coding agents across your repositories.</p>
</div>

- **Side panel**: a tab on the right edge of the screen opens a panel over any app (Control-Option-N toggles it unless you change it).
- **Notes**: plain-Markdown notes kept as files in the root of each repository, a daily document and any other Markdown file you add, edited in the side panel with [swift-markdown-engine](https://github.com/nodes-app/swift-markdown-engine).
- **Sessions**: opens Claude or Codex sessions, with or without a description, in tmux and iTerm, from the menu bar or from text selected in a note.
- **Windows**: arranges the iTerm windows in a grid and focuses them by number.
- **Usage**: Claude and Codex usage in the menu bar.
- **Keep Awake**: keeps the Mac awake, always or while Claude Code is working.
- **Lid Closed**: keeps the Mac working with the lid closed and no monitor or charger, until you turn it off.

It uses [bkf](https://github.com/bernardorspachecods/bkf) to open sessions in their own git worktrees.

## Build and run

Requires macOS 26 and Swift 6.2 (Command Line Tools are enough).

```sh
swift build
scripts/build-app.sh debug      # creates .build/debug/Agentic.app
bkf open dev                    # rebuilds and reopens this checkout's debug app
bkf open install                # installs this checkout's release build in /Applications
bkf check                       # every check that runs on this machine
```

Repository conventions and the document map start at [MAP.md](MAP.md).
