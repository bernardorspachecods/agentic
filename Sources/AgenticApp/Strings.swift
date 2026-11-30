import AgenticCore

/// Every user-visible string of the app, in American English, defined once.
enum Strings {
    static let searchPrompt = "Search"
    static let newNote = "New Note"
    static let createNoteButton = "Create"
    static let deleteNote = "Delete note"
    static let expandRepo = "Expand"
    static let collapseRepo = "Collapse"
    static let addSelectionToBoard = "New To-do from Selection"
    /// The selection's context menu items, which open the New To-do sheet with To-do or Task chosen.
    static let addToBoardMenuItem = "New To-do…"
    static let startTaskMenuItem = "Start Task…"
    static let selectTextFirst = "Select text in the note first."
    static let selectionStaysInNote = "The selected text stays in the note because the description no longer contains all of it."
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
    /// Titles of levels 1, 2 and 3, in order.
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

    // Repositories (Settings tab) and the Open flow
    static let noRepos = "No repositories"
    static let noReposHint = "Use Add Repository to choose a folder."
    static let repositoriesCaption = "Repositories in this list appear in the menu bar. Removing one only removes it from this list; its folder is never touched."
    static let menuBarActionLabel = "Menu bar action"
    /// The footer of the picker: the action a repo runs in the menu bar; the other two are buttons under the list.
    static let menuBarActionCaption = "The action a repository in the menu bar runs. The other two are buttons under the list."
    static let addRepo = "Add Repository…"
    static let removeRepo = "Remove from list"
    static let folderNotFound = "Folder not found"
    /// The Claude label: "Open" and the agent's name, as the Open Claude action and its Settings choice show it.
    static func openSession(_ agent: TaskImplementer) -> String {
        "Open \(implementerName(agent))"
    }
    /// The title of a menu bar action: the header over the repos, the Settings picker's choice.
    static func menuBarActionTitle(_ action: MenuBarAction) -> String {
        switch action {
        case .session: openSession(SessionLaunch.standard.agent)
        case .start: startTaskTitle
        case .note: newNote
        }
    }
    /// The label of a menu bar button: the action's title with "…", since the button asks for the form's panel.
    static func menuBarButtonTitle(_ action: MenuBarAction) -> String {
        menuBarActionTitle(action) + "…"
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

    // Usage panel (CodexBar). Pace text is written from the numbers, never from CodexBar's wording.
    static let claudeName = "Claude"
    static let codexName = "Codex"
    static let codexBarMissing = "CodexBar not installed"
    static let openCodexBarSite = "Open the CodexBar website"
    static let usageUnavailable = "Usage unavailable"
    static let usageLoading = "Reading usage…"
    static let notConfigured = "Not set up in CodexBar"
    static let refreshUsage = "Refresh"
    static let sessionWindow = "Session"
    static let weeklyWindow = "Weekly"
    static let noWindowData = "No data"
    static let estimateNote = "Estimate"
    static let usageTimedOut = "CodexBar did not respond in time."
    static let usageUnrecognized = "CodexBar returned a format the app does not recognize."
    static let usageNoProvider = "CodexBar returned neither Claude nor Codex."

    static func providerName(_ provider: UsageProvider) -> String {
        switch provider {
        case .claude: claudeName
        case .codex: codexName
        case .other(let name): name
        }
    }

    /// The exit status only: CodexBar's stderr is not shown, because it may hold account text.
    static func usageCommandFailed(_ status: Int32) -> String {
        "The CodexBar command failed (code \(status))."
    }

    static func percent(_ value: Int) -> String {
        "\(value)%"
    }

    /// "Resets in 3 h 20 min (5:10 AM)"; `duration` comes from `UsageFormat.duration`.
    static func resetLine(in duration: String, absolute: String) -> String {
        "Resets in \(duration) (\(absolute))"
    }

    static let resetNow = "Resets now"
    static let providerFailed = "CodexBar could not read it"

    // Models (Settings tab)
    static let modelsSettingsTab = "Models"
    static let agentsSection = "Agents"
    static let agentsCaption = "An agent turned off is left out of the usage panel and is not offered when starting a task. At least one stays on."
    static let codexSignInSection = "Codex sign-in"
    static let codexSignIn = "Sign In to Codex Again…"
    static let codexSignInCaption = "Runs codex login in a new iTerm window; finish the sign-in in the browser, then choose Refresh in the panel. When CodexBar reads Codex from the web dashboard instead, sign in again in CodexBar's own settings."
    static let openCodexBar = "Open CodexBar"
    static let codexNotInstalled = "The Codex command line was not found in /opt/homebrew/bin or /usr/local/bin."
    static func codexSignInFailed(_ reason: String) -> String {
        "Couldn't open iTerm for the sign-in: \(reason)"
    }

    // Menu bar item and its panel
    static let menuBarLabel = "Agentic usage and sessions"
    static let menuNoRepos = "No repos yet. Add them in Settings."
    static let openBoard = "Open Board"
    static let openNotes = "Open Notes"

    // Main window sections
    /// The accessibility label of the toolbar's glyph; the window's title stays the app name.
    static let appIconLabel = AgenticInfo.appName
    static let devBuildHelp = "Development build"
    static let notesTitle = "Notes"
    static let sectionsLabel = "Section"
    static let boardTitle = "Board"
    static let dailyTitle = "Daily"
    static let repositoriesTitle = "Repositories"

    // Daily: one file, daily.md, at the root of the agentic repository, shown from the Notes sidebar
    static let dailyUnreadable = "daily.md could not be read as text."
    static let dailySaveFailed = "Could not save daily.md. The text stays in the editor."
    static let dailyLoadFailed = "Could not open daily.md."

    // Board section
    static let repositoryLabel = "Repository"
    static let otherFolderItem = "Other…"
    static let addTask = "New To-do"
    static let addTaskButton = "Add"
    /// The picker's accessibility label. The Claude choice's segment names the agent of `SessionLaunch.standard`, so the label does too.
    static var addOrStartLabel: String {
        "Note, To-do, Task or \(implementerName(SessionLaunch.standard.agent))"
    }
    /// The segment of the New To-do sheet's choice. Claude's segment is the agent's name, as the menu bar's Open Claude row is.
    static func addChoiceSegment(_ choice: AddTaskChoice) -> String {
        switch choice {
        case .note: noteChoice
        case .add: todoChoice
        case .start: taskChoice
        case .session: implementerName(SessionLaunch.standard.agent)
        }
    }
    /// The caption under the description of a New To-do form that opens a session: the session takes no description.
    static func sessionIgnoresDescription() -> String {
        "\(openSession(SessionLaunch.standard.agent)) does not use the description."
    }
    /// The message of a Claude choice that opens while another session is already opening.
    static let sessionAlreadyOpening = "A session is already opening."

    /// The primary button of the New To-do sheet: Create for Note, else the button of the choice (Add, Start or Open).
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
    /// The prompt a Title field shows while it is empty, so the row reads as editable.
    static let requiredField = "Required"
    static let descriptionField = "Description"
    /// The last section of the Start Task sheet: text added to the prompt the session gets, not stored in the to-do.
    static let additionalTextField = "Additional text"
    static func columnTitle(_ kind: BoardColumnKind) -> String {
        switch kind {
        case .todo: "To-do"
        case .working: "Working"
        case .toMerge: "To be merged"
        }
    }
    static let backlogLabel = "Backlog"
    static let editButton = "Edit"
    static let saveButton = "Save"
    static let editDetailTitle = "Edit Details"
    static let backlogEntryChanged = "This backlog entry changed on disk. Reload the board and try again."
    static let backlogEntryUnsafe = "This backlog file is missing, linked, or is not a regular file."
    static let backlogEntryInvalidTitle = "Enter a one-line title."
    static let backlogRenameLinked = "This entry has a task linked to its current heading, so it cannot be renamed."
    static let backlogEditFailed = "Could not save the backlog entry."

    static let showWindow = "Show Window"
    static let addToMergeQueue = "Add to To be merged"
    static let takeOutOfMergeQueue = "Take out of To be merged"
    static let deleteTask = "Delete"
    static let deleteTaskTitle = "Delete task?"
    static let trashZone = "Drop here to delete"
    static let taskWindowClosed = "The task's window is closed."
    static let panePreviewUnavailable = "Preview unavailable"
    static let blankTaskTitle = "The title is empty."

    // Start Task sheet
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
    static let sessionRoleLabel = "Role"
    static func roleName(_ role: SessionRole) -> String {
        switch role {
        case .implementer: "Implementer"
        case .reviewer: "Reviewer"
        }
    }
    /// The other model's section: "Review" when the session implements, "Implementation" when it reviews.
    static func otherSection(_ sessionRole: SessionRole) -> String {
        switch sessionRole.other {
        case .implementer: "Implementation"
        case .reviewer: "Review"
        }
    }
    /// The label of the other model's row: "Reviewer" when the session implements, "Implementer" when it reviews.
    static func otherModelLabel(_ sessionRole: SessionRole) -> String {
        roleName(sessionRole.other)
    }
    static let independentChoice = "Independent"
    static let noneChoice = "None"
    static let invalidModel = "The model must be 1 to 40 letters, digits, dots, underscores or hyphens."
    static let invalidEffort = "The effort must be 1 to 40 letters, digits, dots, underscores or hyphens."

    static func implementerName(_ implementer: TaskImplementer) -> String {
        switch implementer {
        case .claude: claudeName
        case .codex: codexName
        }
    }

    // Board card details: the kind badge, the attention reason, the parent and child lines.
    static let kindHandoff = "Handoff"
    static let kindUnit = "Unit"
    static let attentionPrompt = "Waiting for input"
    static let attentionQuota = "Quota reached"
    static let attentionLaunchFailed = "Launch failed"
    static let attentionEscalated = "Escalated"
    static let attentionPaused = "Paused"
    static let attentionMergeFailed = "Merge failed"

    /// The kind badge. A task of the plain kind shows none, so its label is never drawn; an unknown kind shows its text.
    static func kindLabel(_ kind: BkfKind) -> String {
        switch kind {
        case .task: "Task"
        case .handoff: kindHandoff
        case .unit: kindUnit
        case .other(let text): text
        }
    }

    /// The attention badge. A reason this app does not know shows the text `bkf` printed.
    static func attentionLabel(_ reason: BkfAttentionReason) -> String {
        switch reason {
        case .prompt: attentionPrompt
        case .quota: attentionQuota
        case .launchFailed: attentionLaunchFailed
        case .escalated: attentionEscalated
        case .paused: attentionPaused
        case .mergeFailed: attentionMergeFailed
        case .other(let text): text
        }
    }

    static func partOf(_ title: String) -> String {
        "Part of: \(title)"
    }

    static func childTasks(_ count: Int) -> String {
        count == 1 ? "1 child task" : "\(count) child tasks"
    }

    static func exitCode(_ code: Int) -> String {
        "Exit code \(code)"
    }

    static func backlogOrigin(file: String) -> String {
        "\(backlogLabel) · \(file)"
    }

    static func deleteTaskMessage(title: String) -> String {
        "\"\(title)\" will be deleted."
    }

    static func unreadableTasks(count: Int, folder: String) -> String {
        count == 1
            ? "1 task file could not be read in \(folder)."
            : "\(count) task files could not be read in \(folder)."
    }

    static func windowsUnreadable(_ detail: String) -> String {
        "The tmux windows could not be read: \(detail)"
    }

    static func mergeQueueUnreadable(_ detail: String) -> String {
        "The merge queue could not be read: \(detail)"
    }

    static func boardActionFailed(_ detail: String) -> String {
        "Could not complete the action: \(detail)"
    }

    // bkf: the task store and the launcher that the board and Open Claude go through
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

    static func bkfUnsupportedSchema(_ schema: Int) -> String {
        "bkf writes a data format this app does not read (schema \(schema)). Update the app or bkf."
    }

    // Settings window
    static let terminalTab = "Terminal"
    static let repositoriesTab = "Repositories"
    static let sizeSection = "Size"
    static let positionSection = "iTerm window"
    static let columnsLabel = "Columns"
    static let rowsLabel = "Rows"
    static let settingsCaption = "Applies to new Claude sessions. Sessions that are already open keep their size."
    static let iTermSizeNote = "If iTerm opens its windows at a different size, check the profile's size in iTerm Settings."
    static let restoreDefaults = "Restore Defaults"

    // Shortcuts (Settings tab and the menu commands)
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

    // Window position (Settings window and the placement of new iTerm windows)
    static let positionLabel = "Position"
    static let positionSystem = "Let iTerm decide"
    static let positionCenter = "Center"
    static let positionTopLeft = "Top left"
    static let positionTopRight = "Top right"
    static let positionBottomLeft = "Bottom left"
    static let positionBottomRight = "Bottom right"
    static let positionCustom = "Custom"
    static let positionXLabel = "X"
    static let positionYLabel = "Y"
    static let positionCaption = "Applies to new iTerm windows, on the screen you are using. The window may appear briefly at iTerm's own position before it moves."
    static let unreadableWindowBounds = "The window's position could not be read."

    static func placementFailed(_ reason: String) -> String {
        "Couldn't position the iTerm window: \(reason)"
    }

    // Keep Awake (menu bar panel and Settings tab)
    static let keepAwakeFailed = "Could not keep the Mac awake."
    static let keepAwakeTab = "Keep Awake"

    // Board (Settings tab and the column widths)
    static let boardSettingsTab = "Board"
    static let resetColumnWidths = "Reset Column Widths"
    static let useCurrentWidths = "Use Current Widths"
    static let toDoWidthLabel = "To-do width"
    static let toMergeWidthLabel = "To be merged width"
    static let resetColumnWidthsCaption = "These widths hold until a column is dragged. Reset Column Widths returns to them; Use Current Widths copies the widths on the board into them."
    static let keepAwakeModeSection = "Keep the Mac awake"
    static let keepAwakeNever = "Never"
    static let keepAwakeAlways = "Always"
    static let keepAwakeWhileWorking = "While a task is working"
    static func keepAwakeWhileWorkingCaption(seconds: Int) -> String {
        "While a task is in Working on the Board, the Mac stays awake, and it sleeps normally again once none is. The Board is checked every \(seconds) seconds."
    }
    static let scopeSection = "Scope"
    static let keepAwakeScopeLabel = "Keep awake"
    static let keepAwakeScopeMacOnly = "Mac only"
    static let keepAwakeScopeMacAndDisplay = "Mac and display"
    static let keepAwakeScopeCaption = "Mac only lets the display sleep. Mac and display keeps the display on too. Closing the lid of a MacBook on battery still puts it to sleep: Keep Awake prevents idle sleep only."
    /// The name of the power assertion; it shows in `pmset -g assertions`.
    static let keepAwakeAssertionName = "Agentic Keep Awake"
}
