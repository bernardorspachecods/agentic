import Foundation
import AgenticCore

/// A folder of the invented board samples, `/Volumes/Board/<name>`.
func boardFolder(_ name: String) -> String {
    "/Volumes/Board/\(name)"
}

let boardAttention = #"{"reason": "prompt", "since": "2026-11-20T10:00:00Z", "note": "waiting"}"#
let boardMergeFailed = #"{"reason": "merge-failed", "since": "2026-11-20T10:00:00Z", "note": "tests failed on main"}"#

func boardEntry(_ heading: String, body: String = "", file: String = "backlog.md") -> BacklogEntry {
    BacklogEntry(file: file, heading: heading, body: body, key: "backlog:\(file)#\(heading)")
}

/// A task as `bkf task list --json` prints it, with the fields relevant to board checks.
func boardTask(
    _ id: String, repo: String = boardFolder("a"), title: String? = nil, body: String = "",
    status: String, source: String? = nil, updated: String = "2026-11-20T10:00:00Z",
    kind: String = "task", parent: String? = nil, attention: String = "null", session: String = "null"
) -> BkfTask {
    let sourceJSON = source.map { "\"\($0)\"" } ?? "null"
    let parentJSON = parent.map { "\"\($0)\"" } ?? "null"
    let json = #"""
    {"schema": 1, "id": "\#(id)", "kind": "\#(kind)", "parent": \#(parentJSON), "repo": "\#(repo)", "title": "\#(title ?? id)", "body": "\#(body)", "source": \#(sourceJSON), "status": "\#(status)", "attention": \#(attention), "session": \#(session), "worktree": null, "run_dir": null, "exit": null, "note": null, "created": "2026-11-20T09:00:00Z", "updated": "\#(updated)"}
    """#
    return try! JSONDecoder().decode(BkfTask.self, from: Data(json.utf8))
}
