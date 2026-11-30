import Foundation
import AgenticCore

// Each check prints `PASS <name>` or `FAIL <name>: <why>`; the runner exits 1 if any fails.
// A group that cannot set up its folder prints one `FAIL` line for the whole group.
let groups: [(name: String, run: () async throws -> [Outcome])] = [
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
    ("note excluded id", excludedIDChecks),
    ("repo notes images", repoNotesImageChecks),
    ("repo notes image safety", repoNotesImageSafetyChecks),
    ("folder stamps", stampsChecks),
    ("note sync decision", noteSyncChecks),
    ("note search selection", { noteSearchSelectionChecks() }),
    ("note append", { noteAppendChecks() }),
    ("repo add", repoAddChecks),
    ("repo list and persistence", repoListChecks),
    ("repo order", repoOrderChecks),
    ("repo rename and remove", repoRenameRemoveChecks),
    ("repo unavailable", repoUnavailableChecks),
    ("repo corrupt file", repoCorruptChecks),
    ("repo atomic write", repoAtomicChecks),
    ("tmux displayed panes", tmuxDisplayedPanesChecks),
    ("tmux window panes", { tmuxWindowPanesChecks() }),
    ("terminal size", { terminalSizeChecks() }),
    ("board column widths", { boardColumnWidthsChecks() }),
    ("tmux locator", tmuxLocatorChecks),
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
    ("usage visibility", { usageVisibilityChecks() }),
    ("usage agent visibility", { usageAgentVisibilityChecks() }),
    ("usage failed providers", usageFailedProviderChecks),
    ("codex login", { codexLoginChecks() }),
    ("usage throttle", usageThrottleChecks),
    ("usage format", usageFormatChecks),
    ("task title", { taskTitleChecks() }),
    ("task selection title", { taskSelectionTitleChecks() }),
    ("daily location", { dailyLocationChecks() }),
    ("daily file", dailyFileChecks),
    ("backlog parser", { backlogParserChecks() }),
    ("voice filing catalog", { voiceFilingCatalogChecks() }),
    ("voice filing proposal", { voiceFilingProposalChecks() }),
    ("local model client", localModelClientChecks),
    ("homelab file and locator", { homelabFileChecks() }),
    ("process input", processInputChecks),
    ("voice filer", voiceFilerChecks),
    ("voice note saver", voiceNoteSaverChecks),
    ("backlog reader", backlogReaderChecks),
    ("backlog writer", backlogWriterChecks),
    ("board columns", { boardColumnsChecks() }),
    ("board sidebar", { boardSidebarChecks() }),
    ("board detail", { boardDetailChecks() }),
    ("sidebar rows", { sidebarRowsChecks() }),
    ("sidebar key rule", { sidebarKeyRuleChecks() }),
    ("task launch options", { taskLaunchOptionChecks() }),
    ("task prompt", { taskPromptChecks() }),
    ("prompt images", { promptImagesChecks() }),
    ("bkf decoding", bkfDecodeChecks),
    ("bkf locator and login path", bkfLocatorChecks),
    ("bkf client calls", bkfClientCallChecks),
    ("bkf client errors", bkfClientErrorChecks),
    ("Claude session status", claudeSessionChecks),
    ("bkf late install", { bkfLateInstallChecks() }),
    ("bkf launch reviewer", bkfLaunchReviewerChecks),
    ("session launch", { sessionLaunchChecks() }),
    ("board rules", { boardRulesChecks() }),
    ("board actions", { boardActionChecks() }),
    ("board gestures", { boardGestureChecks() }),
    ("board navigation", { boardNavigationChecks() }),
    ("board drop target", { boardDropTargetChecks() }),
    ("add presentation", { addPresentationChecks() }),
    ("add task choice", { addTaskChoiceChecks() }),
    ("add panel note", { addPanelNoteChecks() }),
    ("add repo choice", { addRepoChoiceChecks() }),
    ("add repo selection", { try addRepoSelectionChecks() }),
    ("add form request", { addFormRequestChecks() }),
    ("selection removal", { selectionRemovalChecks() }),
    ("board card details", { boardDetailsChecks() }),
    ("tmux live windows", { tmuxLiveWindowChecks() }),
    ("board one card per window", { boardWindowDedupeChecks() }),
    ("bkf merge", { try bkfMergeChecks() }),
    ("tmux session names", { tmuxSessionNameChecks() }),
    ("tmux capture pane", { tmuxCapturePaneChecks() }),
    ("pane preview", { panePreviewChecks() }),
    ("bkf store watch", bkfStoreWatchChecks),
    ("bkf process", bkfProcessChecks),
    ("bkf live", bkfLiveChecks),
    ("build channel", { buildChannelChecks() }),
    ("stay behind", { stayBehindChecks() }),
    ("shortcuts", { shortcutChecks() }),
    ("shortcut assign", { shortcutAssignChecks() }),
    ("shortcut stored", { shortcutStoredChecks() }),
    ("shortcut commands", { shortcutCommandActionChecks() }),
    ("keep awake decision", { keepAwakeDecisionChecks() }),
    ("keep awake mode", { keepAwakeModeChecks() }),
    ("keep awake scope", { keepAwakeScopeChecks() }),
    ("keep awake working count", { keepAwakeWorkingCountChecks() }),
    ("menu bar action", { menuBarActionChecks() }),
]

var failures = 0
for group in groups {
    let outcomes: [Outcome]
    do {
        outcomes = try await group.run()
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
