import AgenticCore

@MainActor
struct BoardNoteLinks {
    var removeSelectedText: @MainActor (TaskSelection) -> Bool = { _ in false }
    var createNote: @MainActor (_ repoID: String, _ text: String) -> String? = { _, _ in Strings.createFailed }
    var createNoteFromPanel: @MainActor (_ repoID: String, _ text: String) -> String? = { _, _ in Strings.createFailed }
}
