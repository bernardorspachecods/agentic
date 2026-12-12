import AgenticCore
import Foundation

extension BoardModel {
    func card(id: String) -> BoardCardFacts? {
        cards.first { $0.id == id }
    }

    var isBoardSheetOpen: Bool {
        startItem != nil || detailItem != nil
    }

    var isModalOpen: Bool {
        isBoardSheetOpen || addPresentation.isOpen || message != nil
    }

    func select(card id: String) {
        selectedCardID = id
    }

    func keepSelection(in cards: [BoardCardFacts]) {
        guard let id = selectedCardID else { return }
        if !cards.contains(where: { $0.id == id }) {
            selectedCardID = nil
        }
    }

    var selectedCard: BoardCardFacts? {
        guard !isModalOpen, let id = selectedCardID else { return nil }
        return card(id: id)
    }

    var hasSelectedCard: Bool {
        selectedCard != nil
    }

    func startSelected() {
        guard let card = selectedCard else { return }
        beginStart(card.item)
    }

    func openSelectedDetail() {
        guard let card = selectedCard else { return }
        openDetail(card.item)
    }

    func pressReturn() -> Bool {
        guard hasSelectedCard else { return false }
        startSelected()
        return true
    }

    func pressSpace() -> Bool {
        guard hasSelectedCard else { return false }
        openSelectedDetail()
        return true
    }

    func pressArrow(_ direction: BoardNavigation.Direction) -> Bool {
        guard !isModalOpen,
              let id = BoardNavigation.next(from: selectedCardID, direction: direction, ids: cards.map(\.id)) else { return false }
        selectedCardID = id
        return true
    }

    func pressEscape() -> Bool {
        guard !isModalOpen, selectedCardID != nil else { return false }
        selectedCardID = nil
        return true
    }
}
