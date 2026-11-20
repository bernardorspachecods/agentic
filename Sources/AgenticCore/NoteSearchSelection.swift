import Foundation

/// The rule that picks the note a notes search selects. A search that matches exactly one note opens it,
/// as if the owner had picked it; clearing the search returns to the selection the search began with,
/// unless the owner picked a note by hand during the search. Pure: the caller keeps the state and applies
/// the decision through its own selection path.
public enum SearchSelection {
    /// The selection at the moment a search began. `key` is nil when no note was open then.
    public struct Saved: Equatable, Sendable {
        public let key: NoteKey?

        public init(key: NoteKey?) {
            self.key = key
        }
    }

    /// What the selection does after a query change.
    public enum Change: Equatable, Sendable {
        /// Leave the selection as it is.
        case keep
        /// Select this note, or nothing when nil.
        case select(NoteKey?)
    }

    /// The result of one query change.
    public struct Decision: Equatable, Sendable {
        public let change: Change
        /// The saved selection to keep for the next change; nil once no search is in progress.
        public let saved: Saved?
        /// Whether the selection after the change was made by this rule.
        public let autoSelected: Bool
    }

    /// - Parameters:
    ///   - matches: the matching notes in sidebar order; every note when the query is blank.
    ///   - queryIsBlank: true when the query is blank or only whitespace.
    ///   - current: the selected note, nil when none is selected.
    ///   - currentIsAuto: true when this rule selected the current note.
    ///   - saved: the selection saved when the search began; nil when no search is in progress.
    ///   - savedExists: true when the saved note still exists; false when there is none.
    public static func decide(
        matches: [NoteKey],
        queryIsBlank: Bool,
        current: NoteKey?,
        currentIsAuto: Bool,
        saved: Saved?,
        savedExists: Bool
    ) -> Decision {
        if queryIsBlank {
            guard let saved, currentIsAuto else {
                return Decision(change: .keep, saved: nil, autoSelected: false)
            }
            let target = savedExists ? saved.key : nil
            return Decision(change: .select(target), saved: nil, autoSelected: false)
        }
        // The first query change of a search saves the selection it found.
        let search = saved ?? Saved(key: current)
        guard matches.count == 1, let only = matches.first, only != current else {
            return Decision(change: .keep, saved: search, autoSelected: currentIsAuto)
        }
        return Decision(change: .select(only), saved: search, autoSelected: true)
    }
}
