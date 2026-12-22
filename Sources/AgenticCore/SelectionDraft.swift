import Foundation

public enum SelectionDraft {
    public static func make(selection text: String, root: URL) -> String? {
        guard TaskTitle.fromSelection(text) != nil else { return nil }
        return PromptImages.absolutized(text, root: root)
    }
}
