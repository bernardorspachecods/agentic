import Foundation
import AgenticCore

/// A stored task as `bkf` prints it, with the given id, title, kind, parent, status, attention and exit.
private func detailTask(
    _ id: String, title: String = "Sample title", kind: String = "task", parent: String = "null",
    status: String = "working", attention: String = "null", exit: String = "null", note: String = "a note"
) -> BkfTask {
    let json = bkfTaskJSON(id: id, kind: kind, status: status, parent: parent, attention: attention, exit: exit)
        .replacingOccurrences(of: "\"Sample title\"", with: "\"\(title)\"")
        .replacingOccurrences(of: "\"note\": \"a note\"", with: "\"note\": \"\(note)\"")
    return try! JSONDecoder().decode(BkfTask.self, from: Data(json.utf8))
}

/// `BoardCardDetails.build`: the kind badge (none for a plain task), the attention and its note, the
/// parent title from the whole listing, child counts, and the note and exit code of a failed or review task.
func boardDetailsChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let parent = detailTask("t-parent", title: "Release plan", kind: "handoff", status: "working")
    let child = detailTask("t-child", kind: "unit", parent: "\"t-parent\"", status: "working")
    let sibling = detailTask("t-sibling", kind: "handoff", parent: "\"t-parent\"", status: "todo")
    let listing = [parent, child, sibling]

    let kindFacts = BoardCardDetails.build(for: parent, in: listing)
    outcomes.append(expectEqual("board details: a plain task has no kind badge",
                                BoardCardDetails.build(for: detailTask("t-plain"), in: [detailTask("t-plain")]).kind, nil))
    outcomes.append(expectEqual("board details: a handoff task shows the handoff kind", kindFacts.kind, .handoff))
    outcomes.append(expectEqual("board details: a unit task shows the unit kind",
                                BoardCardDetails.build(for: child, in: listing).kind, .unit))
    let unknownKind = detailTask("t-other", kind: "project")
    outcomes.append(expectEqual("board details: an unknown kind keeps its raw text",
                                BoardCardDetails.build(for: unknownKind, in: [unknownKind]).kind, .other("project")))

    let promptAttention = #"{"reason": "prompt", "since": "2026-11-20T10:00:00Z", "note": "waiting for the owner"}"#
    let attended = detailTask("t-attended", attention: promptAttention)
    let attendedFacts = BoardCardDetails.build(for: attended, in: [attended])
    outcomes.append(expectEqual("board details: the attention reason is kept", attendedFacts.attention?.reason, .prompt))
    outcomes.append(expectEqual("board details: the attention note is kept", attendedFacts.attention?.note, "waiting for the owner"))
    outcomes.append(expectEqual("board details: no attention means no attention",
                                BoardCardDetails.build(for: parent, in: listing).attention, nil))

    outcomes.append(expectEqual("board details: a child shows the parent title from the listing",
                                BoardCardDetails.build(for: child, in: listing).partOf, "Release plan"))
    let orphan = detailTask("t-orphan", parent: "\"t-gone\"")
    outcomes.append(expectEqual("board details: a parent that is not listed shows no part-of line",
                                BoardCardDetails.build(for: orphan, in: [orphan]).partOf, nil))
    outcomes.append(expectEqual("board details: a parent's child count excludes units",
                                kindFacts.childCount, 1))
    outcomes.append(expectEqual("board details: a child counts no children", BoardCardDetails.build(for: child, in: listing).childCount, 0))

    let failed = detailTask("t-failed", status: "failed", exit: "3", note: "tests failed")
    let failedFacts = BoardCardDetails.build(for: failed, in: [failed])
    outcomes.append(expectEqual("board details: a failed task shows its exit code", failedFacts.exit, 3))
    outcomes.append(expectEqual("board details: a failed task shows its note", failedFacts.note, "tests failed"))
    let review = detailTask("t-review", status: "review", exit: "0", note: "ready")
    let reviewFacts = BoardCardDetails.build(for: review, in: [review])
    outcomes.append(expectEqual("board details: a review task shows its note", reviewFacts.note, "ready"))
    outcomes.append(expectEqual("board details: a review task shows no exit code", reviewFacts.exit, nil))
    let working = detailTask("t-working", status: "working", exit: "0", note: "still going")
    let workingFacts = BoardCardDetails.build(for: working, in: [working])
    outcomes.append(expectEqual("board details: a working task shows no note", workingFacts.note, nil))
    outcomes.append(expectEqual("board details: a working task shows no exit code", workingFacts.exit, nil))
    return outcomes + boardUnitSummaryChecks()
}

private func boardUnitSummaryChecks() -> [Outcome] {
    let parent = boardTask("parent", status: "working")
    let units = ["todo", "working", "review", "failed", "done"].map { status in
        boardTask("unit-\(status)", repo: boardFolder("b"), status: status, kind: "unit", parent: parent.id)
    }
    let handoff = boardTask("handoff", status: "review", kind: "handoff", parent: parent.id)
    let unrelatedUnit = boardTask("unrelated", status: "failed", kind: "unit", parent: "another-parent")
    let details = BoardCardDetails.build(for: parent, in: [parent, handoff, unrelatedUnit] + units)
    return [
        expectEqual("board details: todo and working units both count as running", details.units?.running, 2),
        expectEqual("board details: only review unit children count as review", details.units?.review, 1),
        expectEqual("board details: only failed unit children count as failed", details.units?.failed, 1),
        expectEqual("board details: the unit summary joins statuses in order",
                    details.units?.line, "Units: 2 running, 1 in review, 1 failed"),
        expectEqual("board details: the unit summary skips a zero between statuses",
                    BoardCardDetails.build(for: parent, in: [parent, units[1], units[3]]).units?.line,
                    "Units: 1 running, 1 failed"),
        expectEqual("board details: the unit summary omits leading and trailing zero counts",
                    BoardCardDetails.build(for: parent, in: [parent, units[2]]).units?.line, "Units: 1 in review"),
        expectEqual("board details: a review unit alone gives a unit summary",
                    BoardCardDetails.build(for: parent, in: [parent, units[2]]).units?.review, 1),
        expectEqual("board details: a failed unit alone gives a unit summary",
                    BoardCardDetails.build(for: parent, in: [parent, units[3]]).units?.failed, 1),
        expectEqual("board details: non-unit children alone have no unit summary",
                    BoardCardDetails.build(for: parent, in: [parent, handoff, unrelatedUnit]).units, nil),
        expectEqual("board details: only done unit children give no unit summary",
                    BoardCardDetails.build(for: parent, in: [parent, units[4]]).units, nil),
    ]
}
