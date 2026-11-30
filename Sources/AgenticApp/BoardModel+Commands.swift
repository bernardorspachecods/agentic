import AgenticCore
import Foundation

/// The intents of the Card menu. Each acts on the selected card through the calls the card and the keys use:
/// `run(_:on:)` for an action and `openDetail(_:)` for Open Details. The rule for what a card offers is
/// `BoardActions.all(for:)`, the one the card's buttons and menu read, so the menu never offers a different action.
extension BoardModel {
    /// True when a card is selected and still shown, with no sheet or alert open: the Open Details item's condition.
    var hasSelectedCard: Bool {
        selectedCard != nil
    }

    /// True when the selected card is shown and offers `action`: the condition of its Card menu item.
    func canRunOnSelection(_ action: BoardAction) -> Bool {
        guard let card = selectedCard else { return false }
        return BoardActions.all(for: card.item).contains(action)
    }

    /// Runs `action` on the selected card, as the card's button or menu item does. Nothing runs unless
    /// `canRunOnSelection(_:)` holds. Delete asks through the confirm alert, as it does on the card.
    func runOnSelection(_ action: BoardAction) {
        guard canRunOnSelection(action), let card = selectedCard else { return }
        run(action, on: card.item)
    }

    /// Opens the detail view of the selected card, as a double-click and Space do.
    func openSelectedDetail() {
        guard let card = selectedCard else { return }
        openDetail(card.item)
    }
}
