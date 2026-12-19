import AgenticCore

enum Strings {
    static let searchPrompt = "Search"
    static let newNote = "New Note"
    static let createNoteButton = "Create"
    static let deleteNote = "Delete note"
    static let expandRepo = "Expand"
    static let collapseRepo = "Collapse"
    static let addSelectionToBoard = "New To-do from Selection"
    static let addToBoardMenuItem = "New To-do…"
    static let startTaskMenuItem = "Start Task…"
    static let selectTextFirst = "Select text in the note first."
    static let selectionNotRemoved = "The task started, but the selected text could not be removed from the note."
    static let deleteNoteTitle = "Delete note?"
    static let deleteButton = "Delete"
    static let cancelButton = "Cancel"
    static let closeButton = "Close"
    static let noDescription = "This card has no description."
    static func deleteNoteMessage(note: String, repo: String) -> String {
        "\"\(note)\" in \(repo) will be moved to the Trash."
    }
    static let formatMenu = "Format"
    static let cardMenu = "Card"
    static let openDetails = "Open Details"
    static let bold = "Bold"
    static let headingItems = ["Heading 1", "Heading 2", "Heading 3"]
    static let addReposInSettings = "Add repositories in Settings."
    static let noResults = "No results"
    static let noNoteSelected = "No Note Selected"
    static let createFailed = "Could not create the note."
    static let saveFailed = "Could not save the note. The text stays in the editor."
    static let deleteFailed = "Could not delete the note."
    static let loadFailed = "Could not open the note."
    static let imageSaveFailed = "Could not save the image."
    static let conflictBanner = "This note was changed outside the app."
    static let keepMyVersion = "Keep my version"
    static let useDiskVersion = "Use the disk version"
    static let errorTitle = "Error"
    static let okButton = "OK"

    static let noRepos = "No repositories"
    static let noReposHint = "Use Add Repository to choose a folder."
    static let repositoriesCaption = "Repositories in this list appear in the menu bar. Removing one only removes it from this list; its folder is never touched."
    static let menuBarActionLabel = "Menu bar action"
    static let menuBarActionCaption = "The action a repository in the menu bar runs."
    static let addRepo = "Add Repository…"
    static let removeRepo = "Remove from list"
    static let folderNotFound = "Folder not found"
    static func openSession(_ agent: TaskImplementer) -> String {
        "Open \(implementerName(agent))"
    }
    static func menuBarActionTitle(_ action: MenuBarAction) -> String {
        switch action {
        case .session: openSession(SessionLaunch.standard.agent)
        case .start: startTaskTitle
        case .note: newNote
        }
    }
    static let importFailed = "Could not open the chosen folder."
    static let repoListSaveFailed = "Could not save the repository list."
    static let tmuxNotFoundPrefix = "tmux not found. Searched in: "
    static let automationDenied = "Could not control iTerm. To allow it, go to System Settings > Privacy & Security > Automation > Agentic > iTerm."
    static let invalidSession = "The tmux session name is not valid."
    static let unknownRepo = "This repository is no longer in the list."
    static let duplicateRepo = "This repository is already in the list."
    static let blankRepoName = "The repository name is empty."

    static func notADirectory(_ path: String) -> String {
        "Not a folder: \(path)"
    }

    static func pathNotFound(_ path: String) -> String {
        "The folder does not exist: \(path)"
    }

    static func corruptRepoFile(_ path: String) -> String {
        "The repository list is corrupt and was not changed: \(path). Fix or delete that file by hand."
    }

    static func tmuxStepFailed(_ step: String, status: Int32, detail: String) -> String {
        let suffix = detail.isEmpty ? "" : ": \(detail)"
        return "tmux failed at step \(step) (code \(status))\(suffix)"
    }

    static func tmuxNotExecutable(_ path: String) -> String {
        "Could not run tmux at \(path)."
    }

    static func directoryNotFound(_ path: String) -> String {
        "The repository folder does not exist: \(path)"
    }

    static func unexpectedTmuxOutput(step: String) -> String {
        "tmux replied unexpectedly. Step: \(step)."
    }

    static func scriptFailed(_ detail: String) -> String {
        "Could not open the iTerm window: \(detail)"
    }

    static func repoStoreFailed(_ detail: String) -> String {
        "\(repoListSaveFailed) \(detail)"
    }

    static let claudeName = "Claude"
    static let codexName = "Codex"
    static let antigravityName = "Antigravity"
    static let codexBarMissing = "CodexBar not installed"
    static let openCodexBarSite = "Open the CodexBar website"
    static let usageLoading = "Reading usage…"
    static let notConfigured = "Not set up in CodexBar"
    static let refreshUsage = "Refresh"
    static let sessionWindow = "Session"
    static let weeklyWindow = "Weekly"
    static let noWindowData = "No data"
    static let estimateNote = "Estimate"
    static let usageTimedOut = "CodexBar did not respond in time."
    static let usageUnrecognized = "CodexBar returned a format the app does not recognize."

    static func providerName(_ provider: UsageProvider) -> String {
        switch provider {
        case .claude: claudeName
        case .codex: codexName
        case .antigravity: antigravityName
        }
    }

    static func usageCommandFailed(_ status: Int32) -> String {
        "The CodexBar command failed (code \(status))."
    }

    static func percent(_ value: Int) -> String {
        "\(value)%"
    }

    static func resetLine(in duration: String, absolute: String) -> String {
        "Resets in \(duration) (\(absolute))"
    }

    static let resetNow = "Resets now"
    static let resetUnknown = "No reset time yet"

    static func usageAge(_ duration: String) -> String {
        "\(duration) ago"
    }

    static let providerFailed = "CodexBar could not read it"

    static let modelsSettingsTab = "Models"
    static let tasksTab = "Tasks"
    static let taskPrefillSection = "Opening text"
    static let taskPrefillCaption = "A new task's empty description starts with this text, with the cursor a paragraph below it."
    static let agentsSection = "Agents"
    static let agentsCaption = "An agent turned off is left out of the usage panel and is not offered when starting a task. At least one stays on."
    static let accountsSection = "Accounts"
    static let accountsCaption = "Sign in to any account in CodexBar: open its menu bar icon, then Settings, Providers. Choose Refresh in the panel afterwards."
    static let openCodexBar = "Open CodexBar"

    static let menuBarLabel = "Agentic usage and sessions"
    static let menuNoRepos = "No repos yet. Add them in Settings."

    static let appIconLabel = AgenticInfo.appName
    static let devBuildHelp = "Development build"
    static let notesTitle = "Notes"
    static let sectionsLabel = "Section"
    static let boardTitle = "Board"
    static let dailyTitle = "Daily"
    static let repositoriesTitle = "Repositories"

    static let dailyUnreadable = "daily.md could not be read as text."
    static let dailySaveFailed = "Could not save daily.md. The text stays in the editor."
    static let dailyLoadFailed = "Could not open daily.md."

    static let repositoryLabel = "Repository"
    static let otherFolderItem = "Other…"
    static let addTask = "New To-do"
    static let addTaskButton = "Add"
    static var addOrStartLabel: String {
        "Note, To-do, Task or \(implementerName(SessionLaunch.standard.agent))"
    }
    static func addChoiceSegment(_ choice: AddTaskChoice) -> String {
        switch choice {
        case .note: noteChoice
        case .add: todoChoice
        case .start: taskChoice
        case .session: implementerName(SessionLaunch.standard.agent)
        }
    }
    static func sessionIgnoresDescription() -> String {
        "\(openSession(SessionLaunch.standard.agent)) does not use the description."
    }
    static let sessionAlreadyOpening = "A session is already opening."

    static func addChoiceButton(_ choice: AddTaskChoice) -> String {
        switch choice {
        case .note: createNoteButton
        case .add: addTaskButton
        case .start: startButton
        case .session: openButton
        }
    }
    static let noteChoice = "Note"
    static let todoChoice = "To-do"
    static let taskChoice = "Task"
    static let titleField = "Title"
    static let requiredField = "Required"
    static let descriptionField = "Description"
    static let additionalTextField = "Additional text"
    static let todoList = "To-do"
    static let detailSourceLabel = "Source"
    static func detailBacklogSource(file: String) -> String { "Backlog, \(file)" }
    static let backlogLabel = "Backlog"
    static let editButton = "Edit"
    static let saveButton = "Save"
    static let editDetailTitle = "Edit Details"
    static let backlogEntryChanged = "This backlog entry changed on disk. Reload the board and try again."
    static let backlogEntryUnsafe = "This backlog file is missing, linked, or is not a regular file."
    static let backlogEntryInvalidTitle = "Enter a one-line title."
    static let backlogEntryInvalidBody = "The text has a heading that would start another entry."
    static let backlogEditFailed = "Could not save the backlog entry."

    static let showWindow = "Show Window"
    static let blankTaskTitle = "The title is empty."

    static let startTask = "Start"
    static let startTaskTitle = "Start Task"
    static let startButton = "Start"
    static let openButton = "Open"
    static let agentLabel = "Agent"
    static let modelLabel = "Model"
    static let effortLabel = "Effort"
    static let modeLabel = "Mode"
    static let remoteControlLabel = "Remote Control"
    static let removeSelectionLabel = "Remove selected text from note"
    static func modeName(_ mode: TaskMode) -> String {
        switch mode {
        case .free: "Free"
        case .implement: "Implement"
        case .talk: "Talk only"
        }
    }
    static let sessionSection = "Session"
    static let invalidModel = "The model must be 1 to 40 letters, digits, dots, underscores or hyphens."
    static let invalidEffort = "The effort must be 1 to 40 letters, digits, dots, underscores or hyphens."

    static func implementerName(_ implementer: TaskImplementer) -> String {
        switch implementer {
        case .claude: claudeName
        case .codex: codexName
        }
    }







    static func backlogOrigin(file: String) -> String {
        "\(backlogLabel) · \(file)"
    }


    static func boardActionFailed(_ detail: String) -> String {
        "Could not complete the action: \(detail)"
    }

    static let bkfNotInstalled = "bkf is not installed. Install it with: uv tool install --editable <bkf>/bkf/tooling"
    static let bkfTimedOut = "bkf did not respond in time."

    static func bkfRefused(_ detail: String) -> String {
        "bkf refused the request: \(detail)"
    }

    static func bkfUsage(_ detail: String) -> String {
        "bkf rejected the command: \(detail)"
    }

    static func bkfBadOutput(_ detail: String) -> String {
        "bkf replied unexpectedly: \(detail)"
    }


    static let terminalTab = "Terminal"
    static let repositoriesTab = "Repositories"
    static let sizeSection = "Size"
    static let columnsLabel = "Columns"
    static let rowsLabel = "Rows"
    static let settingsCaption = "Applies to new Claude sessions. Sessions that are already open keep their size."
    static let iTermSizeNote = "If iTerm opens its windows at a different size, check the profile's size in iTerm Settings."
    static let restoreDefaults = "Restore Defaults"

    static let shortcutsTab = "Shortcuts"
    static let shortcutsCaption = "Click a shortcut, then press the new keys. Escape cancels; Delete removes the shortcut."
    static let typeShortcut = "Type shortcut…"
    static let noShortcut = "None"
    static let viewMenu = "View"
    static let expandAllRepositories = "Expand All Repositories"
    static let collapseAllRepositories = "Collapse All Repositories"
    static let shortcutNeedsModifier = "A shortcut needs Command (⌘) or Control (⌃)."
    static let shortcutUnsupportedKey = "This key cannot be used in a shortcut."
    static let shortcutReserved = "macOS reserves this shortcut."

    static func shortcutInUse(_ name: String) -> String {
        "Already used by \"\(name)\". Type another shortcut, or press Escape to keep the current one."
    }


    static let arrangeWindows = "Arrange Windows"
    static let gridSection = "Window grid"
    static let gridColumnsLabel = "Columns"
    static let gridRowsLabel = "Rows"
    static let gridHorizontalOverlapLabel = "Horizontal overlap"
    static let gridVerticalOverlapLabel = "Vertical overlap"
    static let gridGroupByRepoLabel = "Group by repository"
    static let gridSwapOnDragLabel = "Swap windows by dragging"
    static let gridAlwaysForNewWindowsLabel = "Always arrange new windows"
    static let gridArrangeOnCloseLabel = "Rearrange when a window is closed"
    static let gridArrangeOnMoveLabel = "Rearrange when a window is moved or resized"
    static let gridCaption = "Arrange Windows places iTerm windows that show a tmux session in this grid on the screen under the pointer, between the menu bar and the Dock. Group by repository keeps the windows of one repository together. A new session window arranges the grid when its repository already has a window open, or always with Always arrange new windows; otherwise it stays where iTerm opens it. Rearranging after a close or a move uses the screen that holds most of the windows. Swap windows by dragging highlights the cell under the pointer while you drag an iTerm window, and releasing it swaps the two windows. With Group by repository, when each column holds one repository's windows, dropping onto another repository's window trades the two repositories' columns."
    static let iTermNotRunning = "iTerm is not running."
    static let noTmuxWindows = "No iTerm windows show a tmux session."
    static let noScreenForGrid = "Couldn't find the screen under the pointer."

    static func arrangeFailed(_ reason: String) -> String {
        "Couldn't arrange the iTerm windows: \(reason)"
    }

    static let windowNotListed = "Accessibility can't find that iTerm window to move."

    static func windowMoveRefused(_ code: Int32) -> String {
        "iTerm refused the window move (Accessibility error \(code))."
    }

    static let keepAwakeFailed = "Could not keep the Mac awake."
    static let keepAwakeTab = "Keep Awake"

    static let keepAwakeModeSection = "Keep the Mac awake"
    static let keepAwakeNever = "Never"
    static let keepAwakeAlways = "Always"
    static let keepAwakeWhileWorking = "While Claude is working"
    static func keepAwakeWhileWorkingCaption(seconds: Int) -> String {
        "While a Claude Code session is working or running a background command, the Mac stays awake, and it sleeps normally again once none is. Codex and Antigravity sessions do not count. Claude is checked every \(seconds) seconds."
    }
    static let scopeSection = "Scope"
    static let keepAwakeScopeLabel = "Keep awake"
    static let keepAwakeScopeMacOnly = "Mac only"
    static let keepAwakeScopeMacAndDisplay = "Mac and display"
    static let keepAwakeScopeCaption = "Mac only lets the display sleep. Mac and display keeps the display on too. To keep working with the lid closed, use the Lid Closed tab."
    static let keepAwakeAssertionName = "Agentic Keep Awake"

    static let lidClosedTab = "Lid Closed"
    static let lidClosedToggle = "Keep working with the lid closed"
    static let lidClosedFooter = "The Mac keeps working with the lid closed, with no monitor or charger, until you turn this off. The limits below can pause it. While it is active, the Mac will not sleep at all, not even from the Apple menu. It needs your password once. A closed Mac in a bag or a hot car can overheat."
    static let lidClosedFailed = "Could not change the sleep setting."
    static let lidClosedPasswordPrompt = "Agentic needs your password once to keep the Mac working with the lid closed."
    static let lidClosedWorksOnBattery = "Work on battery"
    static let lidClosedLimitLabel = "Stop at battery level"
    static let lidClosedLimitNever = "Never"
    static func lidClosedLimitPercent(_ value: Int) -> String {
        "\(value)%"
    }
    static let lidClosedWakeLabel = "Stay awake"
    static let lidClosedWakeUntilOff = "Until I turn it off"
    static let lidClosedWakeWhileWorking = "Only while Claude is working"
    static func lidClosedWakeCaption(seconds: Int) -> String {
        "Only while Claude is working lets the Mac sleep after \(seconds) seconds with no busy Claude session. Codex and Antigravity do not count."
    }
    static let lidClosedPausedOnBattery = "Paused: on battery, and Work on battery is off."
    static let lidClosedPausedLowBattery = "Paused: the battery is at or below the limit."
    static let lidClosedPausedNotWorking = "Paused: no Claude session is busy."
}
