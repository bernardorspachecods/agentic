import Foundation
import AgenticCore

/// Decoding the listing: every field of a full task, the nulls of a bare one, every known value,
/// and the refusals (an unknown value, a foreign schema, text that is not JSON).
func bkfDecodeChecks() throws -> [Outcome] {
    let listing = try BkfTaskListing.decode(Data(bkfSampleListing.utf8))
    let full = listing.tasks[0]
    let bare = listing.tasks[1]
    let noSession = listing.tasks[2]
    func decodes(_ json: String) -> Bool {
        (try? BkfTaskListing.decode(Data(json.utf8))) != nil
    }
    var outcomes = [
        expectEqual("bkf decoding: listing store", listing.store, "/Volumes/Sample/store"),
        expectEqual("bkf decoding: listing generation", listing.generation, 7),
        expectEqual("bkf decoding: listing unreadable ids", listing.unreadable, ["bad-1"]),
        expectEqual("bkf decoding: listing has three tasks", listing.tasks.count, 3),
        expectEqual("bkf decoding: full task id", full.id, "t-001"),
        expectEqual("bkf decoding: full task kind", full.kind, .unit),
        expectEqual("bkf decoding: full task status", full.status, .working),
        expectEqual("bkf decoding: full task parent", full.parent, "t-000"),
        expectEqual("bkf decoding: full task body keeps its line break", full.body, "Sample body\nsecond line"),
        expectEqual("bkf decoding: full task source", full.source, "https://example.com/source"),
        expectEqual("bkf decoding: full task run_dir", full.runDir, "/Volumes/Sample/runs/t-001"),
        expectEqual("bkf decoding: full task exit", full.exit, 0),
        expectEqual("bkf decoding: full task note", full.note, "a note"),
        expectEqual("bkf decoding: full task created stays text", full.created, "2026-11-20T09:00:00Z"),
        expectEqual("bkf decoding: full task updated stays text", full.updated, "2026-11-20T10:00:00Z"),
        expectEqual("bkf decoding: attention reason", full.attention?.reason, .prompt),
        expectEqual("bkf decoding: attention since", full.attention?.since, "2026-11-20T10:00:00Z"),
        expectEqual("bkf decoding: attention note", full.attention?.note, "waiting"),
        expectEqual("bkf decoding: session agent", full.session?.agent, "claude"),
        expectEqual("bkf decoding: session reviewer", full.session?.reviewer, "codex"),
        expectEqual("bkf decoding: session tmux_session maps to tmuxSession", full.session?.tmuxSession, "agentic-sample"),
        expectEqual("bkf decoding: session tmux_window maps to tmuxWindow", full.session?.tmuxWindow, "@3"),
        expectEqual("bkf decoding: worktree branch", full.worktree?.branch, "task/t-001"),
        expectEqual("bkf decoding: worktree head", full.worktree?.head, "abc123"),
        expectEqual("bkf decoding: null parent is nil", bare.parent, nil),
        expectEqual("bkf decoding: null source is nil", bare.source, nil),
        expectEqual("bkf decoding: null attention is nil", bare.attention, nil),
        expectEqual("bkf decoding: null worktree is nil", bare.worktree, nil),
        expectEqual("bkf decoding: null exit is nil", bare.exit, nil),
        expectEqual("bkf decoding: session with null values keeps the object", bare.session?.agent, nil),
        expectEqual("bkf decoding: null session is nil", noSession.session, nil),
        expectEqual("bkf decoding: handoff kind", noSession.kind, .handoff),
        expectEqual("bkf decoding: failed status", noSession.status, .failed),
        expectEqual("bkf decoding: done status", bare.status, .done),
        expectEqual("bkf decoding: ended status", try BkfTaskListing.decode(Data(bkfListingJSON(
            tasks: [bkfTaskJSON(status: "ended")]).utf8)).tasks.first?.status, .ended),
        expectEqual("bkf decoding: to-merge status", try BkfTaskListing.decode(Data(bkfListingJSON(
            tasks: [bkfTaskJSON(status: "to-merge")]).utf8)).tasks.first?.status, .toMerge),
        expect("bkf decoding: an unknown status is refused, so a new status is never shown as a card",
               !decodes(bkfListingJSON(tasks: [bkfTaskJSON(status: "archived")]))),
        expect("bkf decoding: a malformed text is refused", !decodes("not json")),
        expect("bkf decoding: a listing missing its tasks is refused", !decodes(#"{"schema": 1, "store": "/s", "generation": 1, "unreadable": []}"#)),
    ]
    for status in ["todo", "working", "to-merge", "review", "done", "failed", "ended"] {
        outcomes.append(expect("bkf decoding: status \(status) is known", decodes(bkfListingJSON(tasks: [bkfTaskJSON(status: status)]))))
    }
    for kind in ["task", "handoff", "unit"] {
        outcomes.append(expect("bkf decoding: kind \(kind) is known", decodes(bkfListingJSON(tasks: [bkfTaskJSON(kind: kind)]))))
    }
    for kind in ["coordinator", "crew"] {
        outcomes.append(expectEqual("bkf decoding: removed kind \(kind) decodes to other with its text",
                                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(kind: kind)]).utf8)).tasks.first?.kind,
                                    .other(kind)))
    }
    for reason in ["prompt", "quota", "launch-failed", "escalated", "paused", "merge-failed"] {
        let attention = #"{"reason": "\#(reason)", "since": "2026-11-20T10:00:00Z", "note": null}"#
        outcomes.append(expect("bkf decoding: attention \(reason) is known", decodes(bkfListingJSON(tasks: [bkfTaskJSON(attention: attention)]))))
    }
    let launchFailed = try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
        attention: #"{"reason": "launch-failed", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
    outcomes.append(expectEqual("bkf decoding: launch-failed maps to launchFailed",
                                launchFailed.tasks.first?.attention?.reason, .launchFailed))
    outcomes += [
        expectEqual("bkf decoding: removed reason still decodes to other with its text",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
                        attention: #"{"reason": "still", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
                        .tasks.first?.attention?.reason,
                    .other("still")),
        expectEqual("bkf decoding: removed reason overdue decodes to other with its text",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
                        attention: #"{"reason": "overdue", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
                        .tasks.first?.attention?.reason,
                    .other("overdue")),
        expectEqual("bkf decoding: removed reason gone decodes to other with its text",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
                        attention: #"{"reason": "gone", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
                        .tasks.first?.attention?.reason,
                    .other("gone")),
        expect("bkf decoding: an unknown status is refused", !decodes(bkfListingJSON(tasks: [bkfTaskJSON(status: "paused")]))),
        expectEqual("bkf decoding: an unknown kind decodes to other with its text",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(kind: "project")]).utf8)).tasks.first?.kind,
                    .other("project")),
        expectEqual("bkf decoding: an unknown attention reason decodes to other with its text",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
                        attention: #"{"reason": "nap", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
                        .tasks.first?.attention?.reason,
                    .other("nap")),
        expectEqual("bkf decoding: escalated maps to escalated",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
                        attention: #"{"reason": "escalated", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
                        .tasks.first?.attention?.reason,
                    .escalated),
        expectEqual("bkf decoding: paused maps to paused",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
                        attention: #"{"reason": "paused", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8))
                        .tasks.first?.attention?.reason,
                    .paused),
        expectEqual("bkf decoding: an unknown kind keeps the listing readable",
                    try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(id: "t-x", kind: "project"), bkfTaskJSON(id: "t-y")]).utf8)).tasks.count,
                    2),
        expectEqual("bkf decoding: an underscore launch-failed is not launch-failed", try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(
            attention: #"{"reason": "launch_failed", "since": "2026-11-20T10:00:00Z", "note": null}"#)]).utf8)).tasks.first?.attention?.reason,
            .other("launch_failed")),
    ]
    let fresh = try BkfTaskListing.decode(Data(#"""
    {"schema": 1, "store": "/Volumes/Sample/store", "generation": 1, "tasks": [{"schema": 1, "id": "t-010", "kind": "task", "parent": null, "repo": "/Volumes/Sample/repo", "title": "Fresh", "body": "", "source": null, "status": "todo", "attention": null, "session": null, "worktree": null, "run_dir": null, "exit": null, "note": null, "created": "2026-11-20T09:00:00Z", "updated": "2026-11-20T09:00:00Z"}], "unreadable": []}
    """#.utf8))
    let freshTask = fresh.tasks.first
    outcomes += [
        expectEqual("bkf decoding: a fresh task has an empty body", freshTask?.body, ""),
        expectEqual("bkf decoding: a fresh task has a null run_dir", freshTask?.runDir, nil),
        expectEqual("bkf decoding: a fresh task has a null note", freshTask?.note, nil),
        expectEqual("bkf decoding: a fresh task has a null exit", freshTask?.exit, nil),
        expectEqual("bkf decoding: a fresh task has a null parent", freshTask?.parent, nil),
        expectEqual("bkf decoding: a fresh task has a null source", freshTask?.source, nil),
        expectEqual("bkf decoding: a fresh task has null attention", freshTask?.attention, nil),
        expectEqual("bkf decoding: a fresh task has a null session", freshTask?.session, nil),
        expectEqual("bkf decoding: a fresh task has a null worktree", freshTask?.worktree, nil),
    ]
    outcomes += [
        expectError("bkf decoding: a listing with schema 2 is unsupportedSchema(2)", BkfError.unsupportedSchema(2)) {
            try BkfTaskListing.decode(Data(bkfListingJSON(schema: 2, tasks: []).utf8))
        },
        expectError("bkf decoding: a task with schema 2 is unsupportedSchema(2)", BkfError.unsupportedSchema(2)) {
            try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [bkfTaskJSON(schema: 2)]).utf8))
        },
        expectError("bkf decoding: schema 0 is unsupportedSchema(0)", BkfError.unsupportedSchema(0)) {
            try BkfTaskListing.decode(Data(bkfListingJSON(schema: 0, tasks: []).utf8))
        },
    ]
    return outcomes
}
