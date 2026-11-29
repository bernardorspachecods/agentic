import Foundation

/// The file of a repository that a voice note goes into.
public enum VoiceFilingTarget: Equatable, Hashable, Sendable {
    /// An existing notes file of the repository, by its note id (`notes`, `notes2`, ...).
    case note(String)
    /// A notes file that does not exist yet: the save creates the next free one.
    case newNote
    /// The Daily file, `daily.md` at the root of the agentic repository.
    case daily

    /// The value the model reads and writes for this target: the note id, `new` or `daily`.
    public var modelValue: String {
        switch self {
        case .note(let id): id
        case .newNote: "new"
        case .daily: "daily"
        }
    }
}
