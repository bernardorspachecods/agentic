import Foundation

public enum SelectionDraft {
    public static func make(selection text: String, root: URL) -> (title: String, body: String)? {
        guard let title = TaskTitle.fromSelection(text) else { return nil }
        return (title, PromptImages.absolutized(text, root: root))
    }
}
