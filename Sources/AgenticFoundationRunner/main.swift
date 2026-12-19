import Foundation
import AgenticCore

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
    ("note save decision", { noteSaveChecks() }),
    ("side panel list", sidePanelListChecks),
    ("side panel selection", { sidePanelSelectionChecks() }),
    ("side panel titles", { sidePanelTitleChecks() }),
    ("side panel root", sidePanelRootChecks),
    ("side panel rules", { sidePanelRuleChecks() }),
    ("key code lookup", { keyCodeLookupChecks() }),
    ("note search selection", { noteSearchSelectionChecks() }),
    ("repo add", repoAddChecks),
    ("repo list and persistence", repoListChecks),
    ("repo order", repoOrderChecks),
    ("repo rename and remove", repoRenameRemoveChecks),
    ("repo unavailable", repoUnavailableChecks),
    ("repo corrupt file", repoCorruptChecks),
    ("repo atomic write", repoAtomicChecks),
    ("tmux displayed panes", tmuxDisplayedPanesChecks),
    ("terminal size", { terminalSizeChecks() }),
    ("task prefill", { taskPrefillChecks() }),
    ("window changes", { windowChangesChecks() }),
    ("tmux locator", tmuxLocatorChecks),
    ("iterm attach script", itermAttachChecks),
    ("window placement", { windowPlacementChecks() }),
    ("iterm window scripts", { iTermWindowScriptChecks() }),
    ("window catalog", { windowCatalogChecks() }),
    ("screen choice", { screenChoiceChecks() }),
    ("osascript failure", { osascriptFailureChecks() }),
    ("iterm focus scripts", { iTermFocusScriptChecks() }),
    ("osascript listing", { osascriptListingChecks() }),
    ("process timeout", processTimeoutChecks),
    ("usage parser", usageParserChecks),
    ("usage privacy", usagePrivacyChecks),
    ("codexbar client", codexBarClientChecks),
    ("codexbar errors", codexBarErrorChecks),
    ("codexbar locator", codexBarLocatorChecks),
    ("usage visibility", { usageVisibilityChecks() }),
    ("usage agent visibility", { usageAgentVisibilityChecks() }),
    ("antigravity visibility", { antigravityVisibilityChecks() }),
    ("usage reading", { usageReadingChecks() }),
    ("usage pace", { usagePaceChecks() }),
    ("usage format", usageFormatChecks),
    ("task title", { taskTitleChecks() }),
    ("task selection title", { taskSelectionTitleChecks() }),
    ("daily location", { dailyLocationChecks() }),
    ("text file", textFileChecks),
    ("backlog parser", { backlogParserChecks() }),
    ("backlog reader", backlogReaderChecks),
    ("backlog writer", backlogWriterChecks),
    ("backlog append", backlogAppendChecks),
    ("board items", { boardItemsChecks() }),
    ("board sidebar", { boardSidebarChecks() }),
    ("sidebar rows", { sidebarRowsChecks() }),
    ("sidebar key rule", { sidebarKeyRuleChecks() }),
    ("task launch options", { taskLaunchOptionChecks() }),
    ("task prompt", { taskPromptChecks() }),
    ("prompt images", { promptImagesChecks() }),
    ("bkf locator and login path", bkfLocatorChecks),
    ("bkf client calls", bkfClientCallChecks),
    ("bkf client errors", bkfClientErrorChecks),
    ("bkf late install", { bkfLateInstallChecks() }),
    ("bkf launch", bkfLaunchChecks),
    ("session launch", { sessionLaunchChecks() }),
    ("board repo path", { boardRepoPathChecks() }),
    ("board navigation", { boardNavigationChecks() }),
    ("add presentation", { addPresentationChecks() }),
    ("add task choice", { addTaskChoiceChecks() }),
    ("add panel note", { addPanelNoteChecks() }),
    ("add repo choice", { addRepoChoiceChecks() }),
    ("add repo selection", { try addRepoSelectionChecks() }),
    ("add form request", { addFormRequestChecks() }),
    ("selection removal", { selectionRemovalChecks() }),
    ("tmux session names", { tmuxSessionNameChecks() }),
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
    ("keep awake working count", { try keepAwakeWorkingCountChecks() }),
    ("keep awake background count", keepAwakeBackgroundCountChecks),
    ("lid closed decision", { lidClosedDecisionChecks() }),
    ("lid closed stored values", { lidClosedStoredChecks() }),
    ("lid closed sleep engage", { lidClosedSleepEngageChecks() }),
    ("lid closed sleep restore", { lidClosedSleepRestoreChecks() }),
    ("lid closed sleep now", { lidClosedSleepNowChecks() }),
    ("lid closed permission", { lidClosedSleepPermissionChecks() }),
    ("lid closed setup", { lidClosedSetupChecks() }),
    ("lid closed visudo", { try lidClosedVisudoChecks() }),
    ("menu bar action", { menuBarActionChecks() }),
    ("window grid", { windowGridChecks() }),
    ("launch queue", launchQueueChecks),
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
