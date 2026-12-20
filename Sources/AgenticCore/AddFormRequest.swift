import Foundation

public struct AddFormRequest: Equatable, Sendable {
    public let choice: AddTaskChoice?
    public let repoID: String?
    public let serial: Int
    public let title: String
    public let body: String

    public init(choice: AddTaskChoice?, repoID: String?, serial: Int, title: String = "", body: String = "") {
        self.title = title
        self.body = body
        self.choice = choice
        self.repoID = repoID
        self.serial = serial
    }

    /// What the form holds is never replaced: new text goes after it.
    public func description(after typed: String) -> String {
        if NoteRules.isBlank(body) { return typed }
        return NoteRules.isBlank(typed) ? body : "\(typed)\n\n\(body)"
    }

    public func title(after typed: String) -> String {
        NoteRules.isBlank(typed) ? title : typed
    }

    public func applied(to selection: AddFormSelection, available: [String]) -> AddFormSelection {
        let choice = self.choice ?? selection.choice
        guard let repoID else {
            return AddFormSelection(choice: choice, repoSelection: selection.repoSelection)
        }
        var repoSelection = AddRepoSelection(repoID: nil)
        if available.contains(repoID) {
            repoSelection.select(repoID: repoID)
        }
        return AddFormSelection(choice: choice, repoSelection: repoSelection)
    }
}

public struct AddFormSelection: Equatable, Sendable {
    public var choice: AddTaskChoice
    public var repoSelection: AddRepoSelection

    public init(choice: AddTaskChoice, repoSelection: AddRepoSelection) {
        self.choice = choice
        self.repoSelection = repoSelection
    }
}
