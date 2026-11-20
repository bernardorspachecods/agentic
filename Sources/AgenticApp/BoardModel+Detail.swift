import AgenticCore
import Foundation

/// The card detail view: a double-click on a card opens it with the card's full text, and Close or Escape
/// dismisses it. The view renders what this extension gives it.
extension BoardModel {
    /// Opens the detail view for `item`, unless another sheet or alert is open.
    func openDetail(_ item: BoardItem) {
        guard !isModalOpen else { return }
        detailItem = item
    }

    /// Closes the detail view.
    func closeDetail() {
        detailItem = nil
    }

    /// The name of the item's repo, as the cards show it.
    func detailRepoName(for item: BoardItem) -> String {
        BoardRepoPath.label(for: item.repoPath, in: repos)
    }

    /// The complete body, trimmed; nil when it is empty.
    func detailBody(for item: BoardItem) -> String? {
        let trimmed = item.body.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
