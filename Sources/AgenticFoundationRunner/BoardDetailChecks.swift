import Foundation
import AgenticCore

/// `BoardDetail`: the facts a detail view lists for a backlog entry and for each task status, and the status names.
func boardDetailChecks() -> [Outcome] {
    let backlog = BoardItem.backlog(repoPath: boardFolder("a"), entry: BacklogEntry(file: "b.md", heading: "H", body: "", key: "k"))
    func lines(_ item: BoardItem) -> [String] {
        BoardDetail.facts(for: item).map { "\($0.label): \($0.value)" }
    }
    var outcomes = [Outcome]()
    outcomes.append(expectEqual("board detail: a backlog entry shows its file as the source",
                                lines(backlog), ["Source: Backlog, b.md"]))
    outcomes.append(expectEqual("board detail: a to-do with no source shows only its status",
                                lines(.task(boardTask("t", status: "todo"))), ["Status: To-do"]))
    outcomes.append(expectEqual("board detail: a task with a source shows the source after its status",
                                lines(.task(boardTask("t", status: "working", source: "manual"))),
                                ["Status: Working", "Source: manual"]))
    outcomes.append(expectEqual("board detail: an empty source is not shown",
                                lines(.task(boardTask("t", status: "done", source: ""))), ["Status: Done"]))
    outcomes.append(expectEqual("board detail: every status has its name",
                                [BkfStatus.todo, .working, .toMerge, .review, .failed, .done, .ended].map(BoardDetail.statusName),
                                ["To-do", "Working", "To be merged", "Review", "Failed", "Done", "Ended"]))
    return outcomes
}
