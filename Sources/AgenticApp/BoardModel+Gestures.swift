import AgenticCore
import Foundation

/// The board's gestures: a card dragged inside the window onto a column or the trash zone, the card selection,
/// the arrow keys that move it (the rule is `BoardNavigation` in Core) and the keys that act on the selected card. A drag is an in-app gesture, so nothing is placed on the
/// pasteboard and a card released outside the board does nothing. Each drop runs the action the card's menu
/// offers (`BoardActions`), and deletion goes through `delete(_:)`, so the confirm alert still asks first.
extension BoardModel {
    /// The card with `id` as the columns show it; nil when it is hidden or gone.
    func card(id: String) -> BoardCardFacts? {
        for column in columns {
            if let card = column.cards.first(where: { $0.id == id }) { return card }
        }
        return nil
    }

    /// True while the Start Task or the card detail sheet is shown. Each shows the board's message inside itself.
    var isBoardSheetOpen: Bool {
        startItem != nil || detailItem != nil
    }

    /// True while a sheet or an alert is open. The keys and drops do nothing then.
    var isModalOpen: Bool {
        isBoardSheetOpen || addPresentation.isOpen || pendingDeletion != nil || message != nil
    }

    // MARK: - Drag

    /// A drag of card `id`, shown in `column`, began at the first pointer movement. Nothing runs yet. A card
    /// that `BoardActions.isDraggable` refuses starts no drag: no ghost, no trash zone and no highlight.
    func beginDrag(_ id: String, inColumn column: BoardColumnKind) {
        guard !isModalOpen, draggingID == nil, let card = card(id: id),
              BoardActions.isDraggable(card.item, inColumn: column) else { return }
        draggingID = id
        dragLocation = nil
    }

    /// The pointer of the drag moved to `point`, in the board's coordinate space.
    func moveDrag(to point: CGPoint) {
        guard draggingID != nil else { return }
        dragLocation = point
    }

    /// The drag was released at `point`: a column or the trash zone under it runs its drop, any other place
    /// does nothing. The drag ends either way.
    func endDrag(at point: CGPoint) {
        guard let id = draggingID else { return }
        endDragState()
        switch dropTarget(at: point) {
        case .column(let column)?: _ = drop(id, onColumn: column)
        case .trash?: _ = dropOnTrash(id)
        case nil: break
        }
    }

    /// Ends the drag without any action: Escape during a drag.
    func cancelDrag() {
        endDragState()
    }

    private func endDragState() {
        draggingID = nil
        dragLocation = nil
    }

    /// The target under `point` among the reported frames.
    private func dropTarget(at point: CGPoint) -> BoardDropTarget? {
        let frames = dropFrames.map { target, rect in
            (target: target, frame: BoardDropTarget.Frame(
                x: Double(rect.minX), y: Double(rect.minY), width: Double(rect.width), height: Double(rect.height)
            ))
        }
        return BoardDropTarget.at(x: Double(point.x), y: Double(point.y), in: frames)
    }

    /// The target the dragged card would drop on right now: the target under the pointer when it accepts the
    /// card. Columns and the trash zone light up only for this one.
    var highlightedTarget: BoardDropTarget? {
        guard let id = draggingID, let point = dragLocation, let target = dropTarget(at: point) else { return nil }
        return accepts(id, target) ? target : nil
    }

    /// True when a drop of card `id` on `target` would run an action.
    func accepts(_ id: String, _ target: BoardDropTarget) -> Bool {
        switch target {
        case .column(let column): acceptsDrop(id, onColumn: column)
        case .trash: acceptsTrash(id)
        }
    }

    /// True when dropping card `id` on `column` would run an action. The column highlights only while this holds.
    func acceptsDrop(_ id: String, onColumn column: BoardColumnKind) -> Bool {
        guard !isModalOpen, let card = card(id: id) else { return false }
        return BoardActions.dropAction(for: card.item, onColumn: column) != nil
    }

    /// The drop of card `id` on `column`. Returns false when refused.
    func drop(_ id: String, onColumn column: BoardColumnKind) -> Bool {
        guard !isModalOpen, let card = card(id: id),
              let action = BoardActions.dropAction(for: card.item, onColumn: column) else { return false }
        run(action, on: card.item)
        return true
    }

    /// True when dropping card `id` on the trash zone would ask to delete it.
    func acceptsTrash(_ id: String) -> Bool {
        guard !isModalOpen, let card = card(id: id) else { return false }
        return BoardActions.deleteAction(for: card.item) != nil
    }

    /// The drop of card `id` on the trash zone. A card that offers Delete asks through the alert; any other
    /// card is refused. Returns false when refused.
    func dropOnTrash(_ id: String) -> Bool {
        guard acceptsTrash(id), let card = card(id: id), case .task(let task) = card.item else { return false }
        delete(task)
        return true
    }

    // MARK: - Selection and keys

    /// A click on card `id` selects it.
    func select(card id: String) {
        selectedCardID = id
    }

    /// Clears the selection when its card is no longer shown.
    func keepSelection(in columns: [BoardColumnFacts]) {
        guard let id = selectedCardID else { return }
        if !columns.contains(where: { $0.cards.contains { $0.id == id } }) {
            selectedCardID = nil
        }
    }

    /// The selected card, when no sheet or alert is open and it is still shown. The Card menu reads it too.
    var selectedCard: BoardCardFacts? {
        guard !isModalOpen, let id = selectedCardID else { return nil }
        return card(id: id)
    }

    /// Return: the selected card's primary action. False when nothing is selected or the card has none.
    func pressReturn() -> Bool {
        guard let card = selectedCard, let primary = card.primary else { return false }
        run(primary, on: card.item)
        return true
    }

    /// Delete or Backspace: asks to delete the selected card when it offers Delete. False otherwise.
    func pressDelete() -> Bool {
        guard let card = selectedCard, BoardActions.deleteAction(for: card.item) != nil,
              case .task(let task) = card.item else { return false }
        delete(task)
        return true
    }

    /// An arrow key moves the selection through the cards the columns show. False when nothing moves, a sheet
    /// or alert is open, or a drag runs.
    func pressArrow(_ direction: BoardNavigation.Direction) -> Bool {
        guard !isModalOpen, draggingID == nil else { return false }
        let rows = columns.map { $0.cards.map(\.id) }
        guard let id = BoardNavigation.next(from: selectedCardID, direction: direction, columns: rows) else { return false }
        selectedCardID = id
        return true
    }

    /// Space: opens the detail view of the selected card, as a double-click does. False when no card is selected.
    func pressSpace() -> Bool {
        guard draggingID == nil, let card = selectedCard else { return false }
        openDetail(card.item)
        return true
    }

    /// Escape: cancels a drag in progress, else clears the selection. False when neither applies.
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
