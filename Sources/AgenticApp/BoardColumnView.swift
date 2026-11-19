import AgenticCore
import SwiftUI

/// One status column: its name and count, then its cards in a scroll view of their own. Columns share
/// the window's width equally. Renders the facts it is given and reports the action a card asks for.
struct BoardColumnView: View {
    let column: BoardColumnFacts
    let perform: (BoardCardAction, BoardItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
            HStack {
                Text(column.title)
                    .textRole(.groupTitle)
                Spacer()
                Text("\(column.cards.count)")
                    .textRole(.captionSecondary)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: DesignSystem.Space.sm) {
                    ForEach(column.cards) { card in
                        BoardCardView(card: card) { action in
                            perform(action, card.item)
                        }
                    }
                }
            }
        }
        .frame(minWidth: DesignSystem.boardColumnMinWidth, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// One card: its repo when every repo is shown, its origin for a backlog entry, its title, the branch
/// and ready note of a started task, and the first lines of its body, muted. Its actions are in the
/// context menu.
struct BoardCardView: View {
    let card: BoardCardFacts
    let perform: (BoardCardAction) -> Void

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
            Text(card.title)
                .textRole(.body)
            if let branch = card.branch {
                Text(branch)
                    .textRole(.captionSecondary)
                    .lineLimit(1)
            }
            if let readyNote = card.readyNote {
                Text(readyNote)
                    .textRole(.captionSecondary)
            }
            if let body = card.body {
                Text(body)
                    .textRole(.cardBody)
                    .lineLimit(DesignSystem.boardCardBodyLines)
            }
        }
        .padding(DesignSystem.boardCardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .boardCardBackground()
        .contextMenu {
            // The Start action of a to-do goes here, with the unit that starts a task.
            ForEach(card.actions, id: \.self) { action in
                Button(action.title, role: action.isDestructive ? .destructive : nil) {
                    perform(action)
                }
            }
        }
    }
}
