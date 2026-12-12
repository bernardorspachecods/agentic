import AgenticCore

struct BoardCardFacts: Equatable, Identifiable, Sendable {
    let item: BoardItem
    let repoName: String?
    let origin: String
    let body: String?
    let titleMatches: [Range<String.Index>]
    let bodyMatches: [Range<String.Index>]

    var id: String { item.id }
}
