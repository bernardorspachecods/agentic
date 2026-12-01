import AgenticCore
import Foundation

extension BoardModel {
    func card(id: String) -> BoardCardFacts? {
        for column in columns {
            if let card = column.cards.first(where: { $0.id == id }) { return card }
        }
        return nil
    }

    var isBoardSheetOpen: Bool {
        startItem != nil || detailItem != nil
    }

    var isModalOpen: Bool {
        isBoardSheetOpen || addPresentation.isOpen || pendingDeletion != nil || message != nil
    }

    func beginDrag(_ id: String, inColumn column: BoardColumnKind) {
        guard !isModalOpen, draggingID == nil, let card = card(id: id),
              BoardActions.isDraggable(card.item, inColumn: column) else { return }
        draggingID = id
        dragLocation = nil
    }

    func moveDrag(to point: CGPoint) {
        guard draggingID != nil else { return }
        dragLocation = point
    }

    func endDrag(at point: CGPoint) {
        guard let id = draggingID else { return }
        endDragState()
        switch dropTarget(at: point) {
        case .column(let column)?: _ = drop(id, onColumn: column)
        case .trash?: _ = dropOnTrash(id)
        case nil: break
        }
    }

    func cancelDrag() {
        endDragState()
    }

    private func endDragState() {
        draggingID = nil
        dragLocation = nil
    }

    private func dropTarget(at point: CGPoint) -> BoardDropTarget? {
        let frames = dropFrames.map { target, rect in
            (target: target, frame: BoardDropTarget.Frame(
                x: Double(rect.minX), y: Double(rect.minY), width: Double(rect.width), height: Double(rect.height)
            ))
        }
        return BoardDropTarget.at(x: Double(point.x), y: Double(point.y), in: frames)
    }

    var highlightedTarget: BoardDropTarget? {
        guard let id = draggingID, let point = dragLocation, let target = dropTarget(at: point) else { return nil }
        return accepts(id, target) ? target : nil
    }

    func accepts(_ id: String, _ target: BoardDropTarget) -> Bool {
        switch target {
        case .column(let column): acceptsDrop(id, onColumn: column)
        case .trash: acceptsTrash(id)
        }
    }

    func acceptsDrop(_ id: String, onColumn column: BoardColumnKind) -> Bool {
        guard !isModalOpen, let card = card(id: id) else { return false }
        return BoardActions.dropAction(for: card.item, onColumn: column) != nil
    }

    func drop(_ id: String, onColumn column: BoardColumnKind) -> Bool {
        guard !isModalOpen, let card = card(id: id),
              let action = BoardActions.dropAction(for: card.item, onColumn: column) else { return false }
        run(action, on: card.item)
        return true
    }

    func acceptsTrash(_ id: String) -> Bool {
        guard !isModalOpen, let card = card(id: id) else { return false }
        return BoardActions.deleteAction(for: card.item) != nil
    }

    func dropOnTrash(_ id: String) -> Bool {
        guard acceptsTrash(id), let card = card(id: id), case .task(let task) = card.item else { return false }
        delete(task)
        return true
    }

    func select(card id: String) {
        selectedCardID = id
    }

    func keepSelection(in columns: [BoardColumnFacts]) {
        guard let id = selectedCardID else { return }
        if !columns.contains(where: { $0.cards.contains { $0.id == id } }) {
            selectedCardID = nil
        }
    }

    var selectedCard: BoardCardFacts? {
        guard !isModalOpen, let id = selectedCardID else { return nil }
        return card(id: id)
    }

    func pressReturn() -> Bool {
        guard let card = selectedCard, let primary = card.primary else { return false }
        run(primary, on: card.item)
        return true
    }

    func pressDelete() -> Bool {
        guard let card = selectedCard, BoardActions.deleteAction(for: card.item) != nil,
              case .task(let task) = card.item else { return false }
        delete(task)
        return true
    }

    func pressArrow(_ direction: BoardNavigation.Direction) -> Bool {
        guard !isModalOpen, draggingID == nil else { return false }
        let rows = columns.map { $0.cards.map(\.id) }
        guard let id = BoardNavigation.next(from: selectedCardID, direction: direction, columns: rows) else { return false }
        selectedCardID = id
        return true
    }

    func pressSpace() -> Bool {
        guard draggingID == nil, let card = selectedCard else { return false }
        openDetail(card.item)
        return true
    }

    func pressEscape() -> Bool {
        if draggingID != nil {
            cancelDrag()
            return true
        }
        guard !isModalOpen, selectedCardID != nil else { return false }
        selectedCardID = nil
        return true
    }
}
