import AgenticCore
import SwiftUI

struct BoardColumnView: View {
    let column: BoardColumnFacts
    let model: BoardModel
    let select: (String) -> Void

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
                    LazyVStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                        cardViews(cards)
                    }
                }
                .onChange(of: model.selectedCardID) { _, id in
                    if let id, cards.contains(where: { $0.id == id }) {
                        proxy.scrollTo(id)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(DesignSystem.Space.xs)
        .reportsDropFrame(.column(column.kind))
        .boardColumnTarget(model.highlightedTarget == .column(column.kind))
    }

    private func cardViews(_ cards: [BoardCardFacts]) -> some View {
        ForEach(cards) { card in
            BoardCardView(
                card: card,
                isSelected: model.selectedCardID == card.id,
                onSelect: { select(card.id) },
                onOpen: { model.openDetail(card.item) },
                perform: { action in model.run(action, on: card.item) }
            )
            .id(card.id)
            .boardCardDragged(model.draggingID == card.id)
            .simultaneousGesture(dragGesture(for: card))
        }
    }

}

struct BoardCardView: View {
    let card: BoardCardFacts
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void
    let perform: (BoardAction) -> Void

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
