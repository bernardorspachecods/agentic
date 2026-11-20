import AgenticCore
import SwiftUI

/// One status column: its name and count, then its cards in a scroll view of their own. Columns share
/// the window's width equally. Renders the facts it is given and reports the action a card asks for.
struct BoardColumnView: View {
    let column: BoardColumnFacts
    let perform: (BoardAction, BoardItem) -> Void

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

/// One card: its repo when every repo is shown, its origin for a backlog entry, the kind, attention,
/// parent and child lines of a stored task, its title, the branch, the note and exit code of a task to be
/// merged or failed, and the first lines of its body, muted. The search matches in the title and the body
/// are highlighted. Its primary action is a button on the card; every action is in the context menu.
struct BoardCardView: View {
    let card: BoardCardFacts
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
        .contextMenu {
            ForEach(card.actions, id: \.self) { action in
                Button(action.title, role: action.isDestructive ? .destructive : nil) {
                    perform(action)
                }
            }
        }
    }
}

/// The lines a stored task's card adds above its title: its kind, its attention reason with the note,
/// the title of its parent and how many children it has. Shows what `BoardCardDetails` decided.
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
    }
}
