import Foundation
import AgenticCore

/// `AddPresentation`: which places count as open, when the window shows a message, and what a request to open the form does.
func addPresentationChecks() -> [Outcome] {
    [
        expectEqual("add presentation: none is not open", AddPresentation.none.isOpen, false),
        expectEqual("add presentation: the sheet is open", AddPresentation.sheet.isOpen, true),
        expectEqual("add presentation: the panel is open", AddPresentation.panel.isOpen, true),
        expectEqual("add presentation: the window does not show a message while the sheet is open; the sheet shows it",
                    AddPresentation.sheet.showsMessageInWindow(hasMessage: true, boardSheetOpen: false), false),
        expectEqual("add presentation: the window shows a message when no form is open",
                    AddPresentation.none.showsMessageInWindow(hasMessage: true, boardSheetOpen: false), true),
        expectEqual("add presentation: the window shows nothing without a message",
                    AddPresentation.none.showsMessageInWindow(hasMessage: false, boardSheetOpen: false), false),
        expectEqual("add presentation: the window does not repeat a message from the panel",
                    AddPresentation.panel.showsMessageInWindow(hasMessage: true, boardSheetOpen: false), false),
        expectEqual("add presentation: the window does not show a message while the Start Task or detail sheet is open",
                    AddPresentation.none.showsMessageInWindow(hasMessage: true, boardSheetOpen: true), false),
        expectEqual("add presentation: a request to open the sheet opens it when nothing is open",
                    AddPresentation.none.outcome(for: .sheet, isStarting: false), .openSheet),
        expectEqual("add presentation: a request for the panel opens it when nothing is open",
                    AddPresentation.none.outcome(for: .panel, isStarting: false), .openPanel),
        expectEqual("add presentation: an open panel is brought forward for a request to open the sheet",
                    AddPresentation.panel.outcome(for: .sheet, isStarting: false), .showPanel),
        expectEqual("add presentation: an open panel is brought forward for another request for the panel",
                    AddPresentation.panel.outcome(for: .panel, isStarting: false), .showPanel),
        expectEqual("add presentation: an open sheet takes no request for the sheet",
                    AddPresentation.sheet.outcome(for: .sheet, isStarting: false), .ignore),
        expectEqual("add presentation: an open sheet takes no request for the panel",
                    AddPresentation.sheet.outcome(for: .panel, isStarting: false), .ignore),
        expectEqual("add presentation: a running start ignores a request when nothing is open",
                    AddPresentation.none.outcome(for: .sheet, isStarting: true), .ignore),
        expectEqual("add presentation: a running start ignores a request for the open panel",
                    AddPresentation.panel.outcome(for: .sheet, isStarting: true), .ignore),
    ]
}

/// `AddPresentation` and `AddTaskChoice`: the choices each place offers and their order, the choice the form opens on,
/// which choices are remembered, and which may use a folder outside the list.
func addTaskChoiceChecks() -> [Outcome] {
    [
        expectEqual("add choice: the sheet offers Note, To-do, Task and Claude in that order",
                    AddPresentation.sheet.offeredChoices, [.note, .add, .start, .session]),
        expectEqual("add choice: the panel offers Note, To-do, Task and Claude, as the sheet does",
                    AddPresentation.panel.offeredChoices, [.note, .add, .start, .session]),
        expectEqual("add choice: no place offers choices when the form is not shown",
                    AddPresentation.none.offeredChoices, []),
        expectEqual("add choice: the raw values are the stored ones",
                    AddTaskChoice.allCases.map(\.rawValue), ["note", "add", "start", "session"]),
        expectEqual("add choice: a requested choice opens the form",
                    AddPresentation.sheet.openingChoice(requested: .note, remembered: .add), .note),
        expectEqual("add choice: the remembered choice opens the form when none is requested",
                    AddPresentation.sheet.openingChoice(requested: nil, remembered: .add), .add),
        expectEqual("add choice: Task opens the form when nothing is requested or remembered",
                    AddPresentation.sheet.openingChoice(requested: nil, remembered: nil), .start),
        expectEqual("add choice: the panel opens on a requested Note",
                    AddPresentation.panel.openingChoice(requested: .note, remembered: .add), .note),
        expectEqual("add choice: the panel opens on the remembered To-do when nothing is requested",
                    AddPresentation.panel.openingChoice(requested: nil, remembered: .add), .add),
        expectEqual("add choice: the panel opens on Task when nothing is requested or remembered",
                    AddPresentation.panel.openingChoice(requested: nil, remembered: nil), .start),
        expectEqual("add choice: a requested Task beats the remembered To-do",
                    AddPresentation.sheet.openingChoice(requested: .start, remembered: .add), .start),
        expectEqual("add choice: Note is not remembered", AddTaskChoice.note.isRemembered, false),
        expectEqual("add choice: To-do is remembered", AddTaskChoice.add.isRemembered, true),
        expectEqual("add choice: Task is remembered", AddTaskChoice.start.isRemembered, true),
        expectEqual("add choice: Claude is not remembered", AddTaskChoice.session.isRemembered, false),
        expectEqual("add choice: only Task and Claude may use a folder outside the list",
                    AddTaskChoice.allCases.filter(\.allowsFolderOutsideList), [.start, .session]),
    ]
}
