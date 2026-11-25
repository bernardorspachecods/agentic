import AgenticCore
import SwiftUI

/// One status column: its name and count, then its cards in a scroll view of their own. The side columns have a
/// fixed width; Working takes the rest of the row, and its cards flow in a grid. It renders the facts it is given and sends intents to the model: a card
/// action, a selection and the drag of a card. It reports its frame as a drop target and lights up only while
/// a dragged card is over it and would be accepted.
struct BoardColumnView: View {
    let column: BoardColumnFacts
    let model: BoardModel
    /// The width of a side column; Working ignores it and takes the rest of the row.
    let sideWidth: CGFloat
    /// Selects the card with the id and takes the keyboard for the board.
    let select: (String) -> Void

    /// Working is the main column: its cards flow in a grid, and it shows each card's terminal preview.
    private var isWorking: Bool { column.kind == .working }

    /// The drag of a card: it begins at the first movement, follows the pointer and ends on release. A drag
    /// is in the board's space, so a release anywhere is seen, and nothing is placed on the pasteboard.
    private func dragGesture(for card: BoardCardFacts) -> some Gesture {
        DragGesture(
            minimumDistance: DesignSystem.boardDragMinimumDistance,
            coordinateSpace: .named(DesignSystem.boardCoordinateSpace)
        )
        .onChanged { value in
            model.beginDrag(card.id, inColumn: column.kind)
            model.moveDrag(to: value.location)
        }
        .onEnded { value in
            model.endDrag(at: value.location)
        }
    }

    var body: some View {
        let cards = column.cards
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            HStack {
                Text(column.title)
                    .textRole(.groupTitle)
                Spacer()
                Text("\(cards.count)")
                    .textRole(.captionSecondary)
            }
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    cardList(cards)
                }
                // Only the card this column shows is scrolled to; a card in another column is another list's.
                .onChange(of: model.selectedCardID) { _, id in
                    if let id, cards.contains(where: { $0.id == id }) {
                        proxy.scrollTo(id)
                    }
                }
            }
        }
        .frame(
            minWidth: isWorking ? DesignSystem.boardWorkingMinWidth : sideWidth,
            maxWidth: isWorking ? .infinity : sideWidth,
            maxHeight: .infinity,
            alignment: .top
        )
        .padding(DesignSystem.Space.xs)
        .reportsDropFrame(.column(column.kind))
        .boardColumnTarget(model.highlightedTarget == .column(column.kind))
    }

    /// The cards of the column: a grid in Working, a vertical list in the other two columns.
    @ViewBuilder
    private func cardList(_ cards: [BoardCardFacts]) -> some View {
        if isWorking {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: DesignSystem.boardCardMinWidth), spacing: DesignSystem.boardCardGridSpacing)],
                alignment: .leading,
                spacing: DesignSystem.boardCardGridSpacing
            ) {
                cardViews(cards)
            }
        } else {
            LazyVStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                cardViews(cards)
            }
        }
    }

    private func cardViews(_ cards: [BoardCardFacts]) -> some View {
        ForEach(cards) { card in
            BoardCardView(
                card: card,
                isSelected: model.selectedCardID == card.id,
                onSelect: { select(card.id) },
                onOpen: { model.openDetail(card.item) },
                perform: { action in model.run(action, on: card.item) },
                showsPreview: isWorking,
                preview: previewCapture(for: card)
            )
            .id(card.id)
            .boardCardDragged(model.draggingID == card.id)
            .simultaneousGesture(dragGesture(for: card))
        }
    }

    /// The pane capture of a card's task, read from the board's previews; nil when the card is not a task or none is read yet.
    private func previewCapture(for card: BoardCardFacts) -> PaneCapture? {
        guard isWorking, case .task(let task) = card.item else { return nil }
        return model.panePreviews.capture(forTask: task.id)
    }
}

/// One card: its repo when every repo is shown, its origin for a backlog entry, and its details,
/// title and body preview. The title is the card's most prominent line, the repo, kind and other details
/// are smaller, and the body preview is the quietest. Search matches in the title and preview are highlighted.
/// The primary action is a button on the card; the rest of the card's actions are in its context menu, opened
/// with a right click. A click selects it (the accent outline), a double-click opens its detail view, and a
/// drag of it is set up by the column.
struct BoardCardView: View {
    let card: BoardCardFacts
    let isSelected: Bool
    let onSelect: () -> Void
    /// Opens the card's detail view on a double-click.
    let onOpen: () -> Void
    let perform: (BoardAction) -> Void
    /// Shows the terminal preview above the primary button: true for a Working card, with its `preview` (nil while none is read).
    var showsPreview = false
    var preview: PaneCapture? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            if let repoName = card.repoName {
                Text(repoName)
                    .textRole(.cardMeta)
            }
            Text(SearchHighlight.attributed(card.title, matches: card.titleMatches))
                .textRole(.cardTitle)
            ForEach(Array(card.detailLines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .textRole(.cardBody)
            }
            if let body = card.body {
                Text(SearchHighlight.attributed(body, matches: card.bodyMatches))
                    .textRole(.cardBody)
                    .lineLimit(DesignSystem.boardCardBodyLines)
            }
            if showsPreview {
                BoardPanePreview(capture: preview)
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
        .background(DoubleClickCatcher { onOpen() })
        .boardCardSelection(isSelected)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .contextMenu {
            menuItems
        }
    }

    @ViewBuilder
    private var menuItems: some View {
        ForEach(card.menu, id: \.self) { action in
            Button(action.title, role: action.isDestructive ? .destructive : nil) {
                perform(action)
            }
        }
    }
}
