import Foundation
import AgenticCore

func addPresentationChecks() -> [Outcome] {
    [
        expectEqual("add presentation: none is not open", AddPresentation.none.isOpen, false),
        expectEqual("add presentation: the quick form is open", AddPresentation.quick.isOpen, true),
        expectEqual("add presentation: a request for the quick form opens it when nothing is open",
                    AddPresentation.none.outcome(isStarting: false), .open(.quick)),
        expectEqual("add presentation: an open panel is brought forward for a request for the quick form",
                    AddPresentation.quick.outcome(isStarting: false), .show),
        expectEqual("add presentation: a running start ignores a request when nothing is open",
                    AddPresentation.none.outcome(isStarting: true), .ignore),
        expectEqual("add presentation: a running start ignores a request for the open panel",
                    AddPresentation.quick.outcome(isStarting: true), .ignore),
    ]
}

func addTaskChoiceChecks() -> [Outcome] {
    [
        expectEqual("add choice: the quick form offers Note, Task and Claude in that order",
                    AddPresentation.quick.offeredChoices, [.note, .start, .session]),
        expectEqual("add choice: no place offers choices when the form is not shown",
                    AddPresentation.none.offeredChoices, []),
        expectEqual("add choice: the raw values are the stored ones",
                    AddTaskChoice.allCases.map(\.rawValue), ["note", "start", "session"]),
        expectEqual("add choice: a stored To-do is no choice",
                    AddTaskChoice(rawValue: "add"), nil),
        expectEqual("add choice: a requested choice opens the form",
                    AddPresentation.quick.openingChoice(requested: .note, remembered: .session), .note),
        expectEqual("add choice: the remembered choice opens the form when none is requested",
                    AddPresentation.quick.openingChoice(requested: nil, remembered: .session), .session),
        expectEqual("add choice: a remembered To-do that no longer exists opens Task",
                    AddPresentation.quick.openingChoice(requested: nil, remembered: AddTaskChoice(rawValue: "add")), .start),
        expectEqual("add choice: Task opens the form when nothing is requested or remembered",
                    AddPresentation.quick.openingChoice(requested: nil, remembered: nil), .start),
        expectEqual("add choice: a requested Task beats the remembered Claude",
                    AddPresentation.quick.openingChoice(requested: .start, remembered: .session), .start),
        expectEqual("add choice: Note is not remembered", AddTaskChoice.note.isRemembered, false),
        expectEqual("add choice: Task is remembered", AddTaskChoice.start.isRemembered, true),
        expectEqual("add choice: Claude is not remembered", AddTaskChoice.session.isRemembered, false),
        expectEqual("add choice: only Task and Claude may use a folder outside the list",
                    AddTaskChoice.allCases.filter(\.allowsFolderOutsideList), [.start, .session]),
    ]
}
