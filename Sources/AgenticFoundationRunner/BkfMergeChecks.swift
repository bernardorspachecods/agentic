import Foundation
import AgenticCore

/// `bkf merge status --json` decoding and the standing of a task in the queue, the lines the card shows, the
/// message the owner's move types into the window, and the refusals of the merge and send calls.
func bkfMergeChecks() throws -> [Outcome] {
    let status = try BkfMergeStatus.decode(Data(bkfSampleMergeStatus.utf8))
    let queue = status.queues[0]
    var outcomes = [
        expectEqual("bkf merge: store and generation", "\(status.store) \(status.generation)", "/Volumes/Sample/store 8"),
        expectEqual("bkf merge: queue target and head", "\(queue.target ?? "-") \(queue.targetHead ?? "-")", "main abc123"),
        expectEqual("bkf merge: lock task", queue.lock?.task, "t-002"),
        expectEqual("bkf merge: lock lease and phase", "\(queue.lock?.leaseUntil ?? "-") \(queue.lock?.phase ?? "-")",
                    "2026-11-20T10:10:00Z checks"),
        expectEqual("bkf merge: entry states", queue.entries.map(\.state), [.turn, .waiting]),
        expectEqual("bkf merge: entry turn_since", queue.entries[0].turnSince, "2026-11-20T10:00:00Z"),
        expectEqual("bkf merge: events are kept", queue.events.map(\.event), ["enter"]),
        expectEqual("bkf merge: the task in its turn has your turn", status.standing(ofTask: "t-002"), .yourTurn),
        expectEqual("bkf merge: the task behind it has one ahead", status.standing(ofTask: "t-001"), .waiting(ahead: 1)),
        expectEqual("bkf merge: a task that is not queued has no standing", status.standing(ofTask: "t-999"), nil),
    ]
    let zeroBased = try BkfMergeStatus.decode(Data(mergeJSON(entries: [
        (0, "a", "turn"), (1, "b", "waiting"), (2, "c", "waiting"),
    ]).utf8))
    outcomes.append(expectEqual("bkf merge: the ahead count does not depend on the first position",
                                zeroBased.standing(ofTask: "c"), .waiting(ahead: 2)))

    let sparse = try BkfMergeStatus.decode(Data(#"{"schema": 1, "store": "/s", "generation": 1, "queues": [{"entries": [{"position": 1, "task": "x", "state": "waiting"}]}]}"#.utf8))
    outcomes.append(expectEqual("bkf merge: missing optional fields and lists are tolerated",
                                sparse.standing(ofTask: "x"), .waiting(ahead: 0)))
    outcomes.append(expectEqual("bkf merge: a missing events list reads as empty",
                                sparse.queues[0].events, []))
    let unknownState = try BkfMergeStatus.decode(Data(mergeJSON(entries: [(1, "u", "reordering")]).utf8))
    outcomes.append(expectEqual("bkf merge: an unknown state decodes to other with its text",
                                unknownState.queues[0].entries[0].state, .other("reordering")))
    outcomes.append(expectEqual("bkf merge: an unknown state is not the turn",
                                unknownState.standing(ofTask: "u"), .waiting(ahead: 0)))
    let twoQueues = try BkfMergeStatus.decode(Data(#"{"schema": 1, "store": "/s", "generation": 2, "queues": [{"target": "one", "entries": []}, {"target": "two", "entries": [{"position": 1, "task": "y", "state": "turn"}]}]}"#.utf8))
    outcomes.append(expectEqual("bkf merge: a task is found in the queue that lists it",
                                twoQueues.standing(ofTask: "y"), .yourTurn))
    let nullLock = try BkfMergeStatus.decode(Data(#"{"schema": 1, "store": "/s", "generation": 2, "queues": [{"lock": null, "entries": []}]}"#.utf8))
    outcomes.append(expectEqual("bkf merge: a null lock is nil", nullLock.queues[0].lock, nil))

    outcomes.append(expectError("bkf merge: a schema other than 1 is refused",
                                BkfError.unsupportedSchema(2)) {
        try BkfMergeStatus.decode(Data(#"{"schema": 2, "store": "/s", "generation": 1, "queues": []}"#.utf8))
    })
    outcomes.append(expect("bkf merge: text without a queues list is refused",
                           (try? BkfMergeStatus.decode(Data(#"{"schema": 1, "store": "/s", "generation": 1}"#.utf8))) == nil))

    outcomes += [
        expectEqual("bkf merge line: your turn", MergeStanding.yourTurn.line, "Your turn to merge"),
        expectEqual("bkf merge line: next in line", MergeStanding.waiting(ahead: 0).line, "Next in the merge queue"),
        expectEqual("bkf merge line: one task ahead", MergeStanding.waiting(ahead: 1).line, "1 task ahead in the merge queue"),
        expectEqual("bkf merge line: several tasks ahead", MergeStanding.waiting(ahead: 3).line, "3 tasks ahead in the merge queue"),
    ]

    let text = MergeQueueText.asked
    outcomes += [
        expect("bkf merge message: names the git-merge-queue steps, starting with the enter",
               ["bkf merge enter", "bkf merge wait", "bkf merge verify", "bkf merge land", "bkf merge fail --reason"]
                   .allSatisfy { text.contains($0) }),
        expect("bkf merge message: enters from the worktree after the commit",
               text.contains("commit, run `bkf merge enter` from your worktree")),
        expect("bkf merge message: is one line, so it is typed with a single Enter", !text.contains("\n")),
        expect("bkf merge message: does not start with a dash", !text.hasPrefix("-")),
    ]

    let refusedRecorder = BkfRecorder()
    outcomes.append(expectError("bkf merge calls: a message that starts with a dash is refused",
                                BkfError.usage("message starts with a dash")) {
        try bkfTestClient(refusedRecorder).send(id: "t-001", text: "-x")
    })
    outcomes.append(expectError("bkf merge calls: an empty task id is refused for enter",
                                BkfError.usage("task id is empty or starts with a dash")) {
        try bkfTestClient(refusedRecorder).askToMerge(id: "")
    })
    outcomes.append(expect("bkf merge calls: refused calls start no process", refusedRecorder.calls.isEmpty))
    return outcomes + mergeTellChecks()
}

/// `askToMerge` and `leaveMergeAndTell`. Asking types the merge message only: no `bkf merge` command runs, the
/// session enters the queue itself. Leaving runs the merge command first, then the owner's message; no message when
/// the command fails; and a failed message after the command leaves the queue change in place.
private func mergeTellChecks() -> [Outcome] {
    // Fails the `bkf merge <subcommand>` call and answers every other call with success.
    let failing: @Sendable (String) -> BkfRecorder = { subcommand in
        BkfRecorder { arguments in
            if arguments.prefix(2) == ["merge", subcommand] {
                return ProcessResult(status: 1, stdout: "", stderr: "no such task")
            }
            return ProcessResult(status: 0, stdout: "", stderr: "")
        }
    }
    let sendFailing = BkfRecorder { arguments in
        arguments.first == "task"
            ? ProcessResult(status: 1, stdout: "", stderr: "no window")
            : ProcessResult(status: 0, stdout: "", stderr: "")
    }
    let leaveOK = BkfRecorder()
    let askOK = BkfRecorder()
    try? bkfTestClient(leaveOK).leaveMergeAndTell(id: "t-1")
    try? bkfTestClient(askOK).askToMerge(id: "t-1")
    let leaveRefused = failing("leave")
    let askFailing = BkfRecorder { arguments in
        arguments.first == "task"
            ? ProcessResult(status: 1, stdout: "", stderr: "no window")
            : ProcessResult(status: 0, stdout: "", stderr: "")
    }
    let text = MergeQueueText.left
    return [
        expectEqual("merge tell: leave runs first, then the leave message goes to the task's window",
                    leaveOK.calls.map(\.arguments),
                    [["merge", "leave", "--task", "t-1"], ["task", "send", "--text", text, "t-1"]]),
        expectEqual("merge tell: asking types the merge message only, no bkf merge command runs",
                    askOK.calls.map(\.arguments),
                    [["task", "send", "--text", MergeQueueText.asked, "t-1"]]),
        expectError("merge tell: a failed leave is surfaced",
                    BkfError.refused("no such task")) {
            try bkfTestClient(leaveRefused).leaveMergeAndTell(id: "t-1")
        },
        expectEqual("merge tell: a failed leave sends no message",
                    leaveRefused.calls.map(\.arguments), [["merge", "leave", "--task", "t-1"]]),
        expectError("merge tell: a failed ask is surfaced",
                    BkfError.refused("no window")) {
            try bkfTestClient(askFailing).askToMerge(id: "t-1")
        },
        expectError("merge tell: a failed message after leave is surfaced",
                    BkfError.refused("no window")) {
            try bkfTestClient(sendFailing).leaveMergeAndTell(id: "t-1")
        },
        expectEqual("merge tell: a failed message after leave does not undo the leave, nothing is run again",
                    sendFailing.calls.map(\.arguments).map { Array($0.prefix(2)) }, [["merge", "leave"], ["task", "send"]]),
        expect("merge tell: the leave message is one line with no leading dash",
               !text.contains("\n") && !text.hasPrefix("-")),
        expect("merge tell: the leave message tells the agent to stop and not land or re-enter",
               text.contains("stop the merge flow") && text.contains("do not run bkf merge land")
                   && text.contains("re-enter the queue")),
        expect("merge tell: the leave message differs from the ask message", text != MergeQueueText.asked),
    ]
}

/// A merge status with one queue whose entries are `(position, task, state)`.
private func mergeJSON(entries: [(Int, String, String)]) -> String {
    let items = entries.map { #"{"position": \#($0.0), "task": "\#($0.1)", "state": "\#($0.2)"}"# }
    return #"{"schema": 1, "store": "/s", "generation": 1, "queues": [{"entries": [\#(items.joined(separator: ", "))]}]}"#
}
