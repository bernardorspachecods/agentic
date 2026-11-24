import Foundation
import AgenticCore

/// A task as `bkf task list --json` prints it, with invented values. Each nullable field can be
/// replaced by the JSON text given (for example `null`), so the checks build the bare cases too.
func bkfTaskJSON(
    id: String = "t-001", schema: Int = 1, kind: String = "unit", status: String = "working",
    parent: String = "\"t-000\"", source: String = "\"https://example.com/source\"",
    attention: String = #"{"reason": "prompt", "since": "2026-11-20T10:00:00Z", "note": "waiting"}"#,
    session: String = #"{"agent": "claude", "model": "sonnet", "effort": "high", "reviewer": "codex", "tmux_session": "agentic-sample", "tmux_window": "@3"}"#,
    worktree: String = #"{"path": "/Volumes/Sample/wt", "branch": "task/t-001", "head": "abc123"}"#,
    exit: String = "0"
) -> String {
    #"""
    {"schema": \#(schema), "id": "\#(id)", "kind": "\#(kind)", "parent": \#(parent), "repo": "/Volumes/Sample/repo", "title": "Sample title", "body": "Sample body\nsecond line", "source": \#(source), "status": "\#(status)", "attention": \#(attention), "session": \#(session), "worktree": \#(worktree), "run_dir": "/Volumes/Sample/runs/t-001", "exit": \#(exit), "note": "a note", "created": "2026-11-20T09:00:00Z", "updated": "2026-11-20T10:00:00Z"}
    """#
}

/// The listing around some tasks, with the store folder and generation given.
func bkfListingJSON(schema: Int = 1, generation: Int = 7, store: String = "/Volumes/Sample/store", tasks: [String]) -> String {
    #"{"schema": \#(schema), "store": "\#(store)", "generation": \#(generation), "tasks": [\#(tasks.joined(separator: ", "))], "unreadable": ["bad-1"]}"#
}

/// A listing with a full task, a task whose optional values are null, and one with no session.
let bkfSampleListing = bkfListingJSON(tasks: [
    bkfTaskJSON(),
    bkfTaskJSON(
        id: "t-002", kind: "task", status: "done", parent: "null", source: "null", attention: "null",
        session: #"{"agent": null, "model": null, "effort": null, "reviewer": null, "tmux_session": null, "tmux_window": null}"#,
        worktree: "null", exit: "null"
    ),
    bkfTaskJSON(id: "t-003", kind: "handoff", status: "failed", session: "null"),
])

/// What `bkf launch --json` prints for a task launch and for a launch without a task.
let bkfSampleLaunchWithTask = #"{"task": "t-001", "session": "agentic-sample", "window": "@4", "worktree": "/Volumes/Sample/wt", "branch": "task/t-001", "needs_attach": true}"#
let bkfSampleLaunchNoTask = #"{"task": null, "session": "agentic-sample", "window": "@5", "worktree": null, "branch": null, "needs_attach": false}"#

/// What `bkf merge status --json` prints: one queue with a task in its turn and one waiting behind it.
let bkfSampleMergeStatus = #"""
{"schema": 1, "store": "/Volumes/Sample/store", "generation": 8, "queues": [{"repo": "/Volumes/Sample/repo", "target": "main", "target_head": "abc123", "lock": {"task": "t-002", "since": "2026-11-20T10:00:00Z", "lease_until": "2026-11-20T10:10:00Z", "phase": "checks", "stale": false}, "entries": [{"position": 1, "task": "t-002", "branch": "task/t-002", "worktree": "/Volumes/Sample/wt2", "state": "turn", "entered": "2026-11-20T09:50:00Z", "turn_since": "2026-11-20T10:00:00Z", "stale": false}, {"position": 2, "task": "t-001", "branch": "task/t-001", "worktree": "/Volumes/Sample/wt", "state": "waiting", "entered": "2026-11-20T09:55:00Z", "turn_since": null, "stale": false}], "events": [{"at": "2026-11-20T09:55:00Z", "task": "t-001", "event": "enter", "reason": null}]}]}
"""#

/// The task `bkf task new --json` prints.
let bkfSampleNewTask = bkfTaskJSON(id: "t-009", kind: "handoff", status: "todo", parent: "null", source: "null", attention: "null", session: "null", worktree: "null", exit: "null")

/// What `bkf task edit --json` prints after a successful edit.
let bkfSampleEditedTask = #"{"schema": 1, "id": "t-001", "kind": "task", "parent": null, "repo": "/Volumes/Sample/repo", "title": "Edited title", "body": "Edited body\nline two", "source": null, "status": "todo", "attention": null, "session": null, "worktree": null, "run_dir": null, "exit": null, "note": null, "created": "2026-11-20T09:00:00Z", "updated": "2026-11-24T10:00:00Z"}"#

/// Records every call and answers with `answer`, which receives the arguments and may throw. It
/// never starts a process.
final class BkfRecorder: ProcessRunning, @unchecked Sendable {
    struct Call: Equatable {
        let executable: URL
        let arguments: [String]
        let environment: [String: String]
        let timeout: TimeInterval?
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    private let answer: @Sendable ([String]) throws -> ProcessResult

    init(answer: @escaping @Sendable ([String]) throws -> ProcessResult = { _ in ProcessResult(status: 0, stdout: "", stderr: "") }) {
        self.answer = answer
    }

    var calls: [Call] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, timeout: nil)
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        lock.lock()
        recorded.append(Call(executable: executable, arguments: arguments, environment: environment, timeout: timeout))
        lock.unlock()
        return try answer(arguments)
    }
}

/// A value filled in by a call that the checks read afterwards, from any thread.
final class BkfBox<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Value?

    var value: Value? {
        get {
            lock.lock()
            defer { lock.unlock() }
            return stored
        }
        set {
            lock.lock()
            stored = newValue
            lock.unlock()
        }
    }
}

/// A client that runs `/bin/sh` as `bkf` through `runner`, with a fixed login `PATH` and environment.
func bkfTestClient(_ runner: BkfRecorder, timeout: TimeInterval = 20) -> BkfClient {
    BkfClient(
        locate: { URL(fileURLWithPath: "/bin/sh") },
        runner: runner,
        timeout: timeout,
        path: { "/fake/bin:/usr/bin" },
        environment: { ["HOME": "/h", "PATH": "/old"] }
    )
}

/// The environment every fake call must receive: the given one with `PATH` replaced.
let bkfTestEnvironment = ["HOME": "/h", "PATH": "/fake/bin:/usr/bin"]
