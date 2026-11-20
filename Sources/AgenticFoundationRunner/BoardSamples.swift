import Foundation
import AgenticCore

/// A folder of the invented board samples, `/Volumes/Board/<name>`.
func boardFolder(_ name: String) -> String {
    "/Volumes/Board/\(name)"
}

/// A task as `bkf task list --json` prints it, with the given status, folder and source. `updated` is a
/// single digit (0 to 9) that sets the last second of the update time, so the order of tasks can be told.
func boardTask(
    _ id: String, repo: String = boardFolder("a"), title: String? = nil, body: String = "",
    status: String, source: String? = nil, updated: Int = 0
) -> BkfTask {
    let sourceJSON = source.map { "\"\($0)\"" } ?? "null"
    let json = #"""
    {"schema": 1, "id": "\#(id)", "kind": "task", "parent": null, "repo": "\#(repo)", "title": "\#(title ?? id)", "body": "\#(body)", "source": \#(sourceJSON), "status": "\#(status)", "attention": null, "session": null, "worktree": null, "run_dir": null, "exit": null, "note": null, "created": "2026-11-20T09:00:00Z", "updated": "2026-11-20T10:00:0\#(updated)Z"}
    """#
    return try! JSONDecoder().decode(BkfTask.self, from: Data(json.utf8))
}
