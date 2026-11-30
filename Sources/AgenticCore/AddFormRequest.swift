import Foundation

/// A request for the "New To-do" panel to show a choice and, optionally, a repository, as the menu bar's rows ask. The
/// `serial` changes with each request, so a request that repeats is still new to the form that shows it.
public struct AddFormRequest: Equatable, Sendable {
    /// The choice the form switches to; nil keeps the form's choice (a closed panel opens on the remembered one).
    public let choice: AddTaskChoice?
    /// The listed repo to choose; nil keeps the form's repo, and a closed panel opens on the default one.
    public let repoID: String?
    /// Tells this request from the one before it, which may have the same choice and repo.
    public let serial: Int

    public init(choice: AddTaskChoice?, repoID: String?, serial: Int) {
        self.choice = choice
        self.repoID = repoID
        self.serial = serial
    }

    /// The form's choice and repository after this request, from `selection` as the form holds it. A repo in `available`
    /// is chosen, which discards a folder outside the list. A repo that is not available leaves no repo chosen and no
    /// folder, so the form shows none and its Add is disabled; the choice still applies. Without a repo, the repository
    /// selection stays as it is, folder included.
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

/// What the "New To-do" form holds for its choice and repository, the state an `AddFormRequest` changes.
public struct AddFormSelection: Equatable, Sendable {
    public var choice: AddTaskChoice
    public var repoSelection: AddRepoSelection

    public init(choice: AddTaskChoice, repoSelection: AddRepoSelection) {
        self.choice = choice
        self.repoSelection = repoSelection
    }
}
