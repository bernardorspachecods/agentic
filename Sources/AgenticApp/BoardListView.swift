import AgenticCore
import SwiftUI

struct BoardListView: View {
    let model: BoardModel
    let select: (String) -> Void

    var body: some View {
        let cards = model.cards
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            HStack {
                Text(Strings.todoList)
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
    }

    private func cardViews(_ cards: [BoardCardFacts]) -> some View {
        ForEach(cards) { card in
            BoardCardView(
                card: card,
                isSelected: model.selectedCardID == card.id,
                onSelect: { select(card.id) },
                onOpen: { model.openDetail(card.item) },
                onStart: { model.beginStart(card.item) }
            )
            .id(card.id)
        }
    }
}

struct BoardCardView: View {
    let card: BoardCardFacts
    let isSelected: Bool
    let onSelect: () -> Void
    let onOpen: () -> Void
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.xs) {
            if let repoName = card.repoName {
                Text(repoName)
                    .textRole(.cardMeta)
            }
            Text(SearchHighlight.attributed(card.item.title, matches: card.titleMatches))
                .textRole(.cardTitle)
            Text(card.origin)
                .textRole(.cardBody)
            if let body = card.body {
                Text(SearchHighlight.attributed(body, matches: card.bodyMatches))
                    .textRole(.cardBody)
                    .lineLimit(DesignSystem.boardCardBodyLines)
            }
            Button(Strings.startTask, action: onStart)
        }
        .padding(DesignSystem.boardCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .boardCardBackground()
        .background(DoubleClickCatcher { onOpen() })
        .boardCardSelection(isSelected)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }
}
