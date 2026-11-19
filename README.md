# Agentic

A personal macOS app for notes. Its first feature is plain-Markdown notes kept as files in one folder (`~/agentic-notes`), so the notes stay readable and portable without the app, and other programs, such as agents, can create and edit them: the app follows the files. The app is a native SwiftUI shell over a UI-independent core and the [swift-markdown-engine](https://github.com/nodes-app/swift-markdown-engine) editor.

## Build and run

Requires macOS 26 and Swift 6.2 (Command Line Tools are enough).

```sh
swift build
scripts/build-app.sh debug      # creates .build/debug/Agentic.app
scripts/restart-app.sh          # closes old instances, rebuilds, opens the app
scripts/check.sh                # every check that runs on this machine
```

Repository conventions and the document map start at [MAP.md](MAP.md).
