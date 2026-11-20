import AgenticCore
import Foundation

/// One card as the board shows it. The model builds it from a `BoardItem`; the view only renders it. Every card has
/// one layout: the repo on top, the title, then the detail lines and the body in the light detail style, then the
/// primary button.
struct BoardCardFacts: Equatable, Identifiable, Sendable {
    let item: BoardItem
    let title: String
    /// The repo's name, shown only while every repo is shown.
    let repoName: String?
    /// The lines under the title, in order: see `detailLines(origin:branch:details:)`. Empty when there are none.
    let detailLines: [String]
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

extension BoardCardFacts {
    /// The lines a card shows under its title, in order: a backlog entry's origin; a stored task's kind, attention and
    /// its note, queue standing, parent, child count, units, branch, note and exit code. Each one line, nothing above the title.
    static func detailLines(origin: String?, branch: String?, details: BoardCardDetails?) -> [String] {
        var lines = [String]()
        if let origin { lines.append(origin) }
        if let details {
            if let kind = details.kind { lines.append(Strings.kindLabel(kind)) }
            if let attention = details.attention {
                lines.append(Strings.attentionLabel(attention.reason))
                if let note = attention.note, !note.isEmpty { lines.append(note) }
            }
            if let queue = details.queue { lines.append(queue.line) }
            if let partOf = details.partOf { lines.append(Strings.partOf(partOf)) }
            if details.childCount > 0 { lines.append(Strings.childTasks(details.childCount)) }
            if let units = details.units?.line { lines.append(units) }
        }
        if let branch { lines.append(branch) }
        if let note = details?.note { lines.append(note) }
        if let exit = details?.exit { lines.append(Strings.exitCode(exit)) }
        return lines
    }
}

/// One column of the board: its kind, its title and its cards in order.
struct BoardColumnFacts: Equatable, Sendable {
    let kind: BoardColumnKind
    let title: String
    let cards: [BoardCardFacts]
}

extension BoardAction {
    var title: String {
        switch self {
        case .start: Strings.startTask
        case .showWindow: Strings.showWindow
        case .enterMerge: Strings.addToMergeQueue
        case .leaveMerge: Strings.takeOutOfMergeQueue
        case .delete: Strings.deleteTask
        }
    }

    var isDestructive: Bool {
        self == .delete
    }
}
