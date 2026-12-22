import Foundation
import AgenticCore

func menuBarActionChecks() -> [Outcome] {
    [
        expectEqual("menu bar action: default is start", MenuBarAction.default, .start),
        expectEqual("menu bar action: nothing stored gives the default", MenuBarAction(stored: nil), .start),
        expectEqual("menu bar action: an unknown stored value gives the default",
                    MenuBarAction(stored: "open"), .start),
        expectEqual("menu bar action: an empty stored value gives the default", MenuBarAction(stored: ""), .start),
        expectEqual("menu bar action: session is read from its stored text",
                    MenuBarAction(stored: "session"), .session),
        expectEqual("menu bar action: start is read from its stored text", MenuBarAction(stored: "start"), .start),
        expectEqual("menu bar action: note is read from its stored text", MenuBarAction(stored: "note"), .note),
        expectEqual("menu bar action: the stored values are session, start and note",
                    MenuBarAction.allCases.map(\.storageValue), ["session", "start", "note"]),
        expectEqual("menu bar action: each action round trips through its stored text",
                    MenuBarAction.allCases.map { MenuBarAction(stored: $0.storageValue) },
                    MenuBarAction.allCases),
        expectEqual("menu bar action: session asks for the Claude choice", MenuBarAction.session.choice, .session),
        expectEqual("menu bar action: start asks for the Task choice", MenuBarAction.start.choice, .start),
        expectEqual("menu bar action: note asks for the Note choice", MenuBarAction.note.choice, .note),
    ] + menuBarEnablementChecks()
}

private func menuBarEnablementChecks() -> [Outcome] {
    [
        expectEqual("menu bar enabled: an idle row is enabled",
                    MenuBarAction.isEnabled(repoFolderAvailable: true, startRunning: false), true),
        expectEqual("menu bar enabled: a row with a missing folder is disabled",
                    MenuBarAction.isEnabled(repoFolderAvailable: false, startRunning: false), false),
        expectEqual("menu bar enabled: every row is disabled while a session starts, because the form ignores requests",
                    MenuBarAction.isEnabled(repoFolderAvailable: true, startRunning: true), false),
    ]
}
