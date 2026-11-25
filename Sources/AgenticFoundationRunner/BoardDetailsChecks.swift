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
/// parent title from the whole listing, child counts, the note and exit code of a failed or review task, and the
/// merge queue standing of a task in To be merged.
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
    let queued = detailTask("t-queued", status: "to-merge")
    outcomes.append(expectEqual("board details: a task without a merge queue standing shows none",
                                BoardCardDetails.build(for: queued, in: [queued]).queue, nil))
    outcomes.append(expectEqual("board details: a task's merge queue standing is the one given",
                                BoardCardDetails.build(for: queued, in: [queued], queue: .waiting(ahead: 2)).queue,
                                .waiting(ahead: 2)))
    return outcomes + boardUnitSummaryChecks() + boardColumnDetailsChecks()
}

private func boardUnitSummaryChecks() -> [Outcome] {
    let parent = boardTask("parent", status: "working")
    let units = ["todo", "working", "review", "failed", "done", "to-merge"].map { status in
        boardTask("unit-\(status)", repo: boardFolder("b"), status: status, kind: "unit", parent: parent.id)
    }
    let handoff = boardTask("handoff", status: "review", kind: "handoff", parent: parent.id)
    let unrelatedUnit = boardTask("unrelated", status: "failed", kind: "unit", parent: "another-parent")
    let details = BoardCardDetails.build(for: parent, in: [parent, handoff, unrelatedUnit] + units)
    return [
        expectEqual("board details: todo and working units both count as running", details.units?.running, 2),
        expectEqual("board details: only review unit children count as review", details.units?.review, 1),
        expectEqual("board details: only failed unit children count as failed", details.units?.failed, 1),
        expectEqual("board details: only to-merge unit children count as to be merged", details.units?.toMerge, 1),
        expectEqual("board details: the unit summary joins statuses in order",
                    details.units?.line, "Units: 2 running, 1 in review, 1 to be merged, 1 failed"),
        expectEqual("board details: a to-merge unit alone gives a unit summary",
                    BoardCardDetails.build(for: parent, in: [parent, units[5]]).units?.line, "Units: 1 to be merged"),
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
        expectEqual("board details: only legacy done unit children give no unit summary",
                    BoardCardDetails.build(for: parent, in: [parent, units[4]]).units, nil),
    ]
}

/// `BoardCardDetails.shown`: an attention reason other than a failed merge is dropped in every column, a failed
/// merge keeps its reason and note, the unit summary is dropped in Working and kept in the other columns, and a
/// card with no details stays without details.
private func boardColumnDetailsChecks() -> [Outcome] {
    let promptNote = #"{"reason": "prompt", "since": "2026-11-20T10:00:00Z", "note": "waiting for your reply"}"#
    let quotaNote = #"{"reason": "quota", "since": "2026-11-20T10:00:00Z", "note": "usage limit reached"}"#
    let mergeNote = #"{"reason": "merge-failed", "since": "2026-11-20T10:00:00Z", "note": "tests failed on main"}"#
    let waiting = detailTask("t-waiting", status: "working", attention: promptNote)
    let quota = detailTask("t-quota", status: "working", attention: quotaNote)
    let parent = detailTask("t-units-parent", kind: "handoff", status: "working")
    let unitRunning = detailTask("t-unit-running", kind: "unit", parent: "\"t-units-parent\"", status: "working")
    let unitReview = detailTask("t-unit-review", kind: "unit", parent: "\"t-units-parent\"", status: "review")
    let failedMerge = detailTask("t-merge-failed", status: "to-merge", attention: mergeNote)
    let listing = [parent, unitRunning, unitReview]
    let waitingDetails = BoardCardDetails.build(for: waiting, in: [waiting])
    let quotaDetails = BoardCardDetails.build(for: quota, in: [quota])
    let parentDetails = BoardCardDetails.build(for: parent, in: listing)

    let hiddenPrompt = BoardCardDetails.shown(waitingDetails, in: .working)
    let hiddenQuota = BoardCardDetails.shown(quotaDetails, in: .toMerge)
    let workingUnits = BoardCardDetails.shown(parentDetails, in: .working)
    let todoUnits = BoardCardDetails.shown(parentDetails, in: .todo)
    let mergeUnits = BoardCardDetails.shown(parentDetails, in: .toMerge)
    let shownMerge = BoardCardDetails.shown(BoardCardDetails.build(for: failedMerge, in: [failedMerge]), in: .toMerge)
    return [
        expectEqual("board column details: a waiting-for-input reason is hidden in Working",
                    hiddenPrompt?.attention, nil),
        expectEqual("board column details: a waiting-for-input card keeps its other lines",
                    hiddenPrompt?.kind, waitingDetails.kind),
        expectEqual("board column details: a waiting-for-input reason is hidden in To be merged too",
                    BoardCardDetails.shown(waitingDetails, in: .toMerge)?.attention, nil),
        expectEqual("board column details: another reason, a quota, is hidden in To be merged",
                    hiddenQuota?.attention, nil),
        expectEqual("board column details: a failed merge keeps its reason in To be merged",
                    shownMerge?.attention?.reason, .mergeFailed),
        expectEqual("board column details: a failed merge keeps its note in To be merged",
                    shownMerge?.attention?.note, "tests failed on main"),
        expectEqual("board column details: units in Working are hidden",
                    workingUnits?.units, nil),
        expectEqual("board column details: units in Working keep the other lines",
                    workingUnits?.partOf == parentDetails.partOf && workingUnits?.kind == .handoff, true),
        expectEqual("board column details: units in To-do are kept", todoUnits?.units, parentDetails.units),
        expectEqual("board column details: units in To be merged are kept", mergeUnits?.units, parentDetails.units),
        expectEqual("board column details: no details stay without details",
                    BoardCardDetails.shown(nil, in: .working) == nil, true),
    ]
}
