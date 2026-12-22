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
                    AddTaskChoice.allCases.map(\.rawValue), ["note", "start"]),
        expectEqual("add choice: a stored value of a removed choice is no choice",
                    AddTaskChoice(rawValue: "add"), nil),
        expectEqual("add choice: only Claude may use a folder outside the list",
                    AddTaskChoice.allCases.filter(\.allowsFolderOutsideList), [.start]),
    ]
}
