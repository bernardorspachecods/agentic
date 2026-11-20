import Foundation
import AgenticCore

// Each check prints `PASS <name>` or `FAIL <name>: <why>`; the runner exits 1 if any fails.
// A group that cannot set up its folder prints one `FAIL` line for the whole group.
let groups: [(name: String, run: () throws -> [Outcome])] = [
    ("app identity", { [Outcome(name: "AgenticCore app name is Agentic",
                                failure: AgenticInfo.appName == "Agentic" ? nil : "name is \(AgenticInfo.appName)")] }),
    ("list", listChecks),
    ("create", createChecks),
    ("read and write", readWriteChecks),
    ("delete", deleteChecks),
    ("note id safety", noteIDSafetyChecks),
    ("note link safety", noteLinkSafetyChecks),
    ("title", titleChecks),
    ("title markers", titleMarkerChecks),
    ("blank note discard", discardChecks),
    ("search", searchChecks),
    ("search matches", { searchMatchesChecks() }),
    ("image save and import", imageSaveImportChecks),
    ("image import", imageImportChecks),
    ("image markdown", imageMarkdownChecks),
    ("image references", imageReferenceChecks),
    ("image assets link", imageAssetsLinkChecks),
    ("image asset names", imageAssetNamesChecks),
    ("repo note names", { repoNoteNameChecks() }),
    ("repo notes list", repoNotesListChecks),
    ("repo notes create", repoNotesCreateChecks),
    ("repo notes case", repoNotesCaseChecks),
    ("repo notes blank", repoNotesBlankChecks),
    ("repo notes sections", repoNotesSectionChecks),
    ("repo notes keys", repoNotesKeyChecks),
    ("repo notes unreadable", repoNotesUnreadableChecks),
    ("repo notes new note target", repoNotesNewNoteChecks),
    ("repo notes images", repoNotesImageChecks),
    ("repo notes image safety", repoNotesImageSafetyChecks),
    ("folder stamps", stampsChecks),
    ("note sync decision", noteSyncChecks),
    ("note search selection", { noteSearchSelectionChecks() }),
    ("repo session name", repoSessionNameChecks),
    ("repo add", repoAddChecks),
    ("repo list and persistence", repoListChecks),
    ("repo order", repoOrderChecks),
    ("repo rename and remove", repoRenameRemoveChecks),
    ("repo unavailable", repoUnavailableChecks),
    ("repo corrupt file", repoCorruptChecks),
    ("repo atomic write", repoAtomicChecks),
    ("tmux launcher", tmuxLauncherChecks),
    ("tmux displayed panes", tmuxDisplayedPanesChecks),
    ("tmux task window", tmuxTaskWindowChecks),
    ("tmux size", tmuxSizeChecks),
    ("terminal size", { terminalSizeChecks() }),
    ("tmux locator", tmuxLocatorChecks),
    ("tmux real server", tmuxRealServerChecks),
    ("iterm attach script", itermAttachChecks),
    ("window placement", { windowPlacementChecks() }),
    ("iterm window scripts", { iTermWindowScriptChecks() }),
    ("iterm focus scripts", { iTermFocusScriptChecks() }),
    ("process timeout", processTimeoutChecks),
    ("usage parser", usageParserChecks),
    ("usage privacy", usagePrivacyChecks),
    ("codexbar client", codexBarClientChecks),
    ("codexbar errors", codexBarErrorChecks),
    ("codexbar locator", codexBarLocatorChecks),
    ("usage throttle", usageThrottleChecks),
    ("usage format", usageFormatChecks),
    ("task title", { taskTitleChecks() }),
    ("task selection title", { taskSelectionTitleChecks() }),
    ("task file format", taskFileFormatChecks),
    ("task file corrupt", taskFileCorruptChecks),
    ("task store", taskStoreChecks),
    ("task corrupt store", taskCorruptStoreChecks),
    ("task id safety", taskIDSafetyChecks),
    ("task id generation", taskIDGenerationChecks),
    ("task transitions", { taskTransitionChecks() }),
    ("backlog parser", { backlogParserChecks() }),
    ("backlog reader", backlogReaderChecks),
    ("board columns", { boardColumnsChecks() }),
    ("board sidebar", { boardSidebarChecks() }),
    ("sidebar rows", { sidebarRowsChecks() }),
    ("task launch options", { taskLaunchOptionChecks() }),
    ("task worktree", { try taskWorktreeChecks() + taskWorktreeGitChecks() }),
    ("task prompt", { taskPromptChecks() }),
    ("task command line", { taskCommandLineChecks() }),
    ("task launcher", taskLauncherChecks),
    ("task cli", taskCLIChecks),
    ("build channel", { buildChannelChecks() }),
    ("shortcuts", { shortcutChecks() }),
    ("shortcut assign", { shortcutAssignChecks() }),
    ("shortcut stored", { shortcutStoredChecks() }),
    ("keep awake decision", { keepAwakeDecisionChecks() }),
    ("keep awake mode", { keepAwakeModeChecks() }),
    ("keep awake scope", { keepAwakeScopeChecks() }),
    ("keep awake working count", { keepAwakeWorkingCountChecks() }),
]

var failures = 0
for group in groups {
    let outcomes: [Outcome]
    do {
        outcomes = try group.run()
    } catch {
        failures += 1
        print("FAIL \(group.name): setup threw \(error)")
        continue
    }
    for outcome in outcomes {
        if let reason = outcome.skipReason {
            print("SKIP \(outcome.name): \(reason)")
        } else if let why = outcome.failure {
            failures += 1
            print("FAIL \(outcome.name): \(why)")
        } else {
            print("PASS \(outcome.name)")
        }
    }
}

if failures > 0 {
    exit(1)
}
