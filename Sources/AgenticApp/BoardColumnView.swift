import AgenticCore
import SwiftUI

/// One status column: its name and count, then its cards in a scroll view of their own. Columns share
/// the window's width equally. It renders the facts it is given and sends intents to the model: a card
/// action, a selection and the drag of a card. It reports its frame as a drop target and lights up only while
/// a dragged card is over it and would be accepted.
struct BoardColumnView: View {
    let column: BoardColumnFacts
    let model: BoardModel
    /// Selects the card with the id and takes the keyboard for the board.
    let select: (String) -> Void

    /// The drag of a card: it begins at the first movement, follows the pointer and ends on release. A drag
    /// is in the board's space, so a release anywhere is seen, and nothing is placed on the pasteboard.
    private func dragGesture(for card: BoardCardFacts) -> some Gesture {
        DragGesture(
            minimumDistance: DesignSystem.boardDragMinimumDistance,
            coordinateSpace: .named(DesignSystem.boardCoordinateSpace)
        )
        .onChanged { value in
            model.beginDrag(card.id)
            model.moveDrag(to: value.location)
        }
        .onEnded { value in
            model.endDrag(at: value.location)
        }
    }

    var body: some View {
        let cards = model.visibleCards(in: column)
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            HStack {
                Text(column.title)
                    .textRole(.groupTitle)
                Spacer()
                Text("\(cards.count)")
                    .textRole(.captionSecondary)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    ForEach(cards) { card in
                        BoardCardView(
                            card: card,
                            isSelected: model.selectedCardID == card.id,
                            onSelect: { select(card.id) },
                            perform: { action in model.run(action, on: card.item) }
                        )
                        .boardCardDragged(model.draggingID == card.id)
                        .simultaneousGesture(dragGesture(for: card))
                    }
                    if !column.olderCards.isEmpty {
                        Button(action: model.toggleOlderDone) {
                            Text(model.showsOlderDone ? Strings.hideOlderDone : Strings.olderDone(column.olderCards.count))
                                .textRole(.captionSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .frame(minWidth: DesignSystem.boardColumnMinWidth, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(DesignSystem.Space.xs)
        .reportsDropFrame(.column(column.kind))
        .boardColumnTarget(model.highlightedTarget == .column(column.kind))
    }
}

/// One card: its repo when every repo is shown, its origin for a backlog entry, and its details,
/// title and body preview. Search matches in the title and preview are highlighted.
/// Its primary action is a button on the card; every action is in the context menu. A click
/// selects it (the accent outline), and a drag of it is set up by the column.
struct BoardCardView: View {
    let card: BoardCardFacts
    let isSelected: Bool
    let onSelect: () -> Void
    let perform: (BoardAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            if let repoName = card.repoName {
                Text(repoName)
                    .textRole(.captionSecondary)
            }
            if let origin = card.origin {
                Text(origin)
                    .textRole(.captionSecondary)
            }
            if let details = card.details {
                BoardCardDetailsLines(details: details)
            }
            Text(SearchHighlight.attributed(card.title, matches: card.titleMatches))
                .textRole(.body)
            if let branch = card.branch {
                Text(branch)
                    .textRole(.captionSecondary)
                    .lineLimit(1)
            }
            if let note = card.details?.note {
                Text(note)
                    .textRole(.captionSecondary)
            }
            if let exit = card.details?.exit {
                Text(Strings.exitCode(exit))
                    .textRole(.captionSecondary)
            }
            if let body = card.body {
                Text(SearchHighlight.attributed(body, matches: card.bodyMatches))
                    .textRole(.cardBody)
                    .lineLimit(DesignSystem.boardCardBodyLines)
            }
            if let primary = card.primary {
                Button(primary.title) {
                    perform(primary)
                }
            }
        }
        .padding(DesignSystem.boardCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .boardCardBackground()
        .boardCardSelection(isSelected)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .contextMenu {
            ForEach(card.actions, id: \.self) { action in
                Button(action.title, role: action.isDestructive ? .destructive : nil) {
                    perform(action)
                }
            }
        }
    }
}

/// The details a stored task's card adds above its title, as decided by `BoardCardDetails`.
struct BoardCardDetailsLines: View {
    let details: BoardCardDetails

    var body: some View {
        if let kind = details.kind {
            Text(Strings.kindLabel(kind))
                .textRole(.captionSecondary)
        }
        if let attention = details.attention {
            Text(Strings.attentionLabel(attention.reason))
                .textRole(.caption)
            if let note = attention.note, !note.isEmpty {
                Text(note)
                    .textRole(.captionSecondary)
            }
        }
        if let partOf = details.partOf {
            Text(Strings.partOf(partOf))
                .textRole(.captionSecondary)
        }
        if details.childCount > 0 {
            Text(Strings.childTasks(details.childCount))
                .textRole(.captionSecondary)
        }
        if let unitLine = details.units?.line {
            Text(unitLine)
                .textRole(.captionSecondary)
                .lineLimit(1)
                .help(unitLine)
        }
    }
}
