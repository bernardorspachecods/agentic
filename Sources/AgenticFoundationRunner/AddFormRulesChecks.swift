import Foundation
import AgenticCore

func addFormOpenChecks() -> [Outcome] {
    [
        expectEqual("add form: a request opens a closed form",
                    AddFormRules.request(isOpen: false, isStarting: false), .open),
        expectEqual("add form: a request brings an open form forward",
                    AddFormRules.request(isOpen: true, isStarting: false), .show),
        expectEqual("add form: a running start ignores a request when the form is closed",
                    AddFormRules.request(isOpen: false, isStarting: true), .ignore),
        expectEqual("add form: a running start ignores a request for the open form",
                    AddFormRules.request(isOpen: true, isStarting: true), .ignore),
    ]
}

func addTaskChoiceChecks() -> [Outcome] {
    [
        expectEqual("add choice: the raw values are the stored ones",
                    AddTaskChoice.allCases.map(\.rawValue), ["note", "start", "session"]),
        expectEqual("add choice: a stored value of a removed choice is no choice",
                    AddTaskChoice(rawValue: "add"), nil),
        expectEqual("add choice: a requested choice opens the form",
                    AddFormRules.openingChoice(requested: .note, remembered: .session), .note),
        expectEqual("add choice: the remembered choice opens the form when none is requested",
                    AddFormRules.openingChoice(requested: nil, remembered: .session), .session),
        expectEqual("add choice: a stored value that is no choice opens Task",
                    AddFormRules.openingChoice(requested: nil, remembered: AddTaskChoice(rawValue: "add")), .start),
        expectEqual("add choice: Task opens the form when nothing is requested or remembered",
                    AddFormRules.openingChoice(requested: nil, remembered: nil), .start),
        expectEqual("add choice: a requested Task beats the remembered Claude",
                    AddFormRules.openingChoice(requested: .start, remembered: .session), .start),
        expectEqual("add choice: Note is not remembered", AddTaskChoice.note.isRemembered, false),
        expectEqual("add choice: Task is remembered", AddTaskChoice.start.isRemembered, true),
        expectEqual("add choice: Claude is not remembered", AddTaskChoice.session.isRemembered, false),
        expectEqual("add choice: only Task and Claude may use a folder outside the list",
                    AddTaskChoice.allCases.filter(\.allowsFolderOutsideList), [.start, .session]),
    ]
}
