import Foundation
import AgenticCore

/// `MenuBarAction`: the default, the stored text and its fallback, the round trip, the form choice of each
/// action, the buttons under the list in their fixed order, and which rows and buttons are enabled.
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
        expectEqual("menu bar action: the buttons under the list are start, note and session",
                    MenuBarAction.buttonOrder, [.start, .note, .session]),
        expectEqual("menu bar action: the other actions of session are start then note",
                    MenuBarAction.session.otherActions, [.start, .note]),
        expectEqual("menu bar action: the other actions of start are note then session",
                    MenuBarAction.start.otherActions, [.note, .session]),
        expectEqual("menu bar action: the other actions of note are start then session",
                    MenuBarAction.note.otherActions, [.start, .session]),
    ] + menuBarEnablementChecks()
}

/// `MenuBarAction.isEnabled`: a row needs its folder; Open Claude's row waits for a launch, the other two rows and
/// every button wait for the open sheet and a running start.
private func menuBarEnablementChecks() -> [Outcome] {
    func enabled(
        _ action: MenuBarAction, _ control: MenuBarControl, folder: Bool = true, launching: Bool = false,
        sheet: Bool = false, start: Bool = false
    ) -> Bool {
        action.isEnabled(
            at: control, repoFolderAvailable: folder, launching: launching, sheetOpen: sheet, startRunning: start
        )
    }
    return [
        expectEqual("menu bar enabled: an idle row is enabled for every action",
                    MenuBarAction.allCases.map { enabled($0, .repoRow) }, [true, true, true]),
        expectEqual("menu bar enabled: a row with a missing folder is disabled for every action",
                    MenuBarAction.allCases.map { enabled($0, .repoRow, folder: false) }, [false, false, false]),
        expectEqual("menu bar enabled: Open Claude's row is disabled while a launch runs",
                    enabled(.session, .repoRow, launching: true), false),
        expectEqual("menu bar enabled: Open Claude's row ignores an open sheet and a running start",
                    enabled(.session, .repoRow, sheet: true, start: true), true),
        expectEqual("menu bar enabled: Start Task's row ignores a launch",
                    enabled(.start, .repoRow, launching: true), true),
        expectEqual("menu bar enabled: Start Task's row is disabled while the sheet is open",
                    enabled(.start, .repoRow, sheet: true), false),
        expectEqual("menu bar enabled: New Note's row is disabled while a start runs",
                    enabled(.note, .repoRow, start: true), false),
        expectEqual("menu bar enabled: every button is enabled when nothing blocks it",
                    MenuBarAction.allCases.map { enabled($0, .button) }, [true, true, true]),
        expectEqual("menu bar enabled: every button is disabled while the sheet is open",
                    MenuBarAction.allCases.map { enabled($0, .button, sheet: true) }, [false, false, false]),
        expectEqual("menu bar enabled: every button is disabled while a start runs",
                    MenuBarAction.allCases.map { enabled($0, .button, start: true) }, [false, false, false]),
        expectEqual("menu bar enabled: Open Claude's button ignores a launch",
                    enabled(.session, .button, launching: true), true),
        expectEqual("menu bar enabled: every button is disabled when no repo folder exists",
                    MenuBarAction.allCases.map { enabled($0, .button, folder: false) }, [false, false, false]),
    ]
}
