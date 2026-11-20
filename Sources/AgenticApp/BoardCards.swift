import AgenticCore
import Foundation

/// One card as the board shows it. The model builds it from a `BoardItem`; the view only renders it.
struct BoardCardFacts: Equatable, Identifiable, Sendable {
    let item: BoardItem
    let title: String
    /// The repo's name, shown only while every repo is shown.
    let repoName: String?
    /// "Backlog" and the file of a backlog entry; nil for a stored task.
    let origin: String?
    /// The branch of a started task (working, review or failed), when it has one.
    let branch: String?
    /// The kind, attention, parent, children, note and exit of a stored task; nil for a backlog entry.
    let details: BoardCardDetails?
    /// The first lines of the body, trimmed; nil when the body is empty.
    let body: String?
    /// Where the board's query matches in the title, for the highlight. Empty while the query is blank.
    let titleMatches: [Range<String.Index>]
    /// Where the board's query matches in the body preview, for the highlight. Empty while the query is blank.
    let bodyMatches: [Range<String.Index>]
    /// The action the card shows as a button; nil when it shows none.
    let primary: BoardAction?
    /// The actions the card's menu lists: every action but the primary one. Empty shows no menu button.
    let menu: [BoardAction]

    var id: String { item.id }
}

/// One column of the board: its kind, its title and its cards in order.
struct BoardColumnFacts: Equatable, Sendable {
    let kind: BoardColumnKind
    let title: String
    let cards: [BoardCardFacts]
    /// The filtered older group, populated only for Done.
    let olderCards: [BoardCardFacts]
}

extension BoardAction {
    var title: String {
        switch self {
        case .start: Strings.startTask
        case .showWindow: Strings.showWindow
        case .markDone: Strings.markDone
        case .delete: Strings.deleteTask
        }
    }

    var isDestructive: Bool {
        self == .delete
    }
}
