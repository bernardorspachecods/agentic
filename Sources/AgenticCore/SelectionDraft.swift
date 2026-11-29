import Foundation

/// The to-do a selected text in a note or in Daily becomes: its title (`TaskTitle.fromSelection`) and its body,
/// with every relative image made absolute against the repo's folder, so the body stays valid in any repo.
/// Pure: it reads no file and writes nothing.
public enum SelectionDraft {
    /// The title and body of a selection, or nil when no line of it has a title (blank, or images only).
    public static func make(selection text: String, root: URL) -> (title: String, body: String)? {
        guard let title = TaskTitle.fromSelection(text) else { return nil }
        return (title, PromptImages.absolutized(text, root: root))
    }
}
