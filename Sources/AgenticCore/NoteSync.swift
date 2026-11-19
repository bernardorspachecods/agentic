import Foundation

/// The rule that decides what the open note does when the folder changed. Pure: it compares
/// texts only, so a note the app just saved always matches its own `loaded` text and is never
/// treated as an outside change.
public enum NoteSync {
    /// What the app does with the open note.
    public enum Action: Equatable, Sendable {
        /// Nothing differs from what the app last read or wrote.
        case unchanged
        /// Disk changed and the editor has no unsaved text: show the disk text.
        case reload
        /// Disk changed to exactly what the editor holds: adopt it as the last read text.
        case converged
        /// Disk changed and the editor has unsaved text: keep both, ask the user.
        case conflict
        /// The file is gone (deleted or renamed outside the app).
        case missing
    }

    /// - Parameters:
    ///   - loaded: the text last read from or written to the note.
    ///   - editor: the text in the editor now.
    ///   - disk: the text on disk, or nil when the file is gone.
    public static func decide(loaded: String, editor: String, disk: String?) -> Action {
        guard let disk else { return .missing }
        if disk == loaded { return .unchanged }
        if disk == editor { return .converged }
        if editor == loaded { return .reload }
        return .conflict
    }
}
