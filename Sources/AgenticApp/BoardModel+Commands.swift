import AgenticCore
import Foundation

extension BoardModel {
    var hasSelectedCard: Bool {
        selectedCard != nil
    }

    func canRunOnSelection(_ action: BoardAction) -> Bool {
        guard let card = selectedCard else { return false }
        return BoardActions.all(for: card.item).contains(action)
    }

    func runOnSelection(_ action: BoardAction) {
        guard canRunOnSelection(action), let card = selectedCard else { return }
        run(action, on: card.item)
    }

    func openSelectedDetail() {
        guard let card = selectedCard else { return }
        openDetail(card.item)
    }
}
