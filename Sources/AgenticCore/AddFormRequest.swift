import Foundation

public struct AddFormRequest: Equatable, Sendable {
    public let choice: AddTaskChoice?
    public let repoID: String?
    public let serial: Int
    public let body: String

    public init(choice: AddTaskChoice?, repoID: String?, serial: Int, body: String = "") {
        self.body = body
        self.choice = choice
        self.repoID = repoID
        self.serial = serial
    }

    public func description(after typed: String) -> String {
        if NoteRules.isBlank(body) { return typed }
        if NoteRules.isBlank(typed) { return body }
        let end = typed.lastIndex { !$0.isWhitespace } ?? typed.startIndex
        return "\(typed[...end])\n\n\(body)"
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
