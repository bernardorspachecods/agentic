import AgenticCore
import Foundation

struct BoardCardFacts: Equatable, Identifiable, Sendable {
    let item: BoardItem
    let title: String
    let repoName: String?
    let detailLines: [String]
    let body: String?
    let titleMatches: [Range<String.Index>]
    let bodyMatches: [Range<String.Index>]
    let primary: BoardAction?
    let menu: [BoardAction]

    var id: String { item.id }
}

extension BoardCardFacts {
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
