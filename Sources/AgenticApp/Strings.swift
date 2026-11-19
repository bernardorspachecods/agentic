import AgenticCore

/// Every user-visible string of the app, in American English, defined once.
enum Strings {
    static let searchPrompt = "Search"
    static let newNote = "New note"
    static let deleteNote = "Delete note"
    static let formatMenu = "Format"
    static let bold = "Bold"
    /// Titles of levels 1, 2 and 3, in order.
    static let headingItems = ["Heading 1", "Heading 2", "Heading 3"]
    static let noNotes = "No notes"
    static let noResults = "No results"
    static let chooseNote = "Choose or create a note"
    static let untitledNote = NoteRules.untitledTitle
    static let createFailed = "Could not create the note."
    static let saveFailed = "Could not save the note. The text stays in the editor."
    static let deleteFailed = "Could not delete the note."
    static let loadFailed = "Could not open the note."
    static let imageSaveFailed = "Could not save the image."
    static let listFailed = "Could not read the notes folder."
    static let conflictBanner = "This note was changed outside the app."
    static let keepMyVersion = "Keep my version"
    static let useDiskVersion = "Use the disk version"
    static let errorTitle = "Error"
    static let okButton = "OK"

    // Mode switch and repos window
    static let modeLabel = "Mode"
    static let notesMode = "Notes"
    static let reposMode = "Repos"
    static let noRepos = "No repositories"
    static let noReposHint = "Use the + button to add a repository's folder."
    static let addRepo = "Add repository"
    static let removeRepo = "Remove from list"
    static let chooseRepo = "Choose a repository"
    static let folderNotFound = "Folder not found"
    static let openClaude = "Open Claude"
    static let launching = "Opening Claude…"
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

    /// "spent 53%", and "spent 53% · expected 22%" when the expected share is known.
    static func spent(_ spent: Int, expected: Int?) -> String {
        guard let expected else { return "spent \(percent(spent))" }
        return "spent \(percent(spent)) · expected \(percent(expected))"
    }

    /// The short caption under a gauge: "31% above expected", "16% below expected" or
    /// "on pace". Always in terms of what is spent.
    static func paceCaption(_ direction: PaceDirection, points: Int) -> String {
        switch direction {
        case .above: "\(percent(points)) above expected"
        case .below: "\(percent(points)) below expected"
        case .onPace: "on pace"
        }
    }

    /// The caption of a window's pace, with " · runs out in …" when it will not last to the reset.
    static func paceCaption(_ pace: UsagePace) -> String {
        let base = paceCaption(
            UsageFormat.paceDirection(pace.deltaPercent),
            points: UsageFormat.paceSize(pace.deltaPercent)
        )
        guard !pace.willLastToReset, let eta = pace.etaSeconds else { return base }
        return "\(base) · runs out in \(UsageFormat.duration(seconds: eta))"
    }

    /// The full sentence in the details: "you've spent 31% above expected; at this rate it runs out
    /// in 1 d 8 h, before the reset".
    static func paceSentence(_ pace: UsagePace) -> String {
        let points = UsageFormat.paceSize(pace.deltaPercent)
        let head = switch UsageFormat.paceDirection(pace.deltaPercent) {
        case .above: "you've spent \(percent(points)) above expected"
        case .below: "you've spent \(percent(points)) below expected"
        case .onPace: "you've spent on pace"
        }
        if pace.willLastToReset {
            return "\(head); at this rate it lasts to the reset"
        }
        guard let eta = pace.etaSeconds else {
            return "\(head); at this rate it will not last to the reset"
        }
        return "\(head); at this rate it runs out in \(UsageFormat.duration(seconds: eta)), before the reset"
    }

    static func resetLine(relative: String, absolute: String) -> String {
        "Resets \(relative) (\(absolute))"
    }

    // Menu bar item and its panel
    static let menuBarLabel = "Agentic usage and sessions"
    static let menuNoRepos = "No repos yet"
    static let openAgentic = "Open Agentic"
    static let quitAgentic = "Quit Agentic"
    static let dismissButton = "Dismiss"

    static func openClaudeIn(_ repo: String) -> String {
        "Open Claude in \(repo)"
    }

    // Settings window
    static let terminalTab = "Terminal"
    static let terminalWindowsSection = "Terminal windows"
    static let columnsLabel = "Columns"
    static let rowsLabel = "Rows"
    static let settingsCaption = "Applies to new Claude sessions. Sessions that are already open keep their size."
    static let iTermSizeNote = "If iTerm opens its windows at a different size, check the profile's size in iTerm Settings."
    static let restoreDefaults = "Restore Defaults"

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
}
