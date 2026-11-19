import Foundation
import AgenticCore

/// create, read, update, delete, list order and the ignored and unreadable files.
func taskStoreChecks() throws -> [Outcome] {
    try withSandbox { base in
        let directory = base.appendingPathComponent("tasks", isDirectory: true)
        let store = TaskStore(directory: directory)
        var outcomes = [Outcome]()
        outcomes.append(expectEqual("task store: a missing folder is an empty list",
                                    try store.list(), TaskList(tasks: [], unreadable: [])))
        let first = try store.create(repoID: "r", title: "  Second\nin time ", now: localDate(2026, 11, 19, 9, 0))
        let second = try store.create(repoID: "r", title: "First", now: localDate(2026, 11, 19, 8, 0))
        outcomes.append(expectEqual("task store: create gives status todo", first.status, .todo))
        outcomes.append(expectEqual("task store: create cleans the title", first.title, "Second in time"))
        outcomes.append(expectEqual("task store: created and updated are now",
                                    first.updated, first.created))
        outcomes.append(expect("task store: the folder holds one file per task",
                               (try? directoryNames(directory)) == [first.id + ".md", second.id + ".md"].sorted()))
        outcomes.append(expectEqual("task store: read gives the created card", try store.read(id: first.id), first))

        // Ignored and unreadable files: only `<valid id>.md` is a task.
        try write(directory.appendingPathComponent(first.id + ".prompt.md"), "prompt")
        try write(directory.appendingPathComponent(".DS_Store"), "x")
        try write(directory.appendingPathComponent("notes.txt"), "x")
        try write(directory.appendingPathComponent("Upper.md"), "x")
        try write(directory.appendingPathComponent("t20261119-143200-zzzz.md"), "not a task")
        let listed = try store.list()
        outcomes.append(expectEqual("task store: list is sorted by created, the earlier first",
                                    listed.tasks.map(\.id), [second.id, first.id]))
        outcomes.append(expectEqual("task store: other files are ignored, not reported",
                                    listed.unreadable, ["t20261119-143200-zzzz.md"]))

        // Update changes only what the closure sets, never id or created.
        let changed = try store.update(id: first.id, now: localDate(2026, 11, 19, 10, 0)) { task in
            try task.start(implementer: "ana")
        }
        outcomes.append(expectEqual("task store: update applies the change", changed.status, .working))
        outcomes.append(expectEqual("task store: update sets updated to now",
                                    changed.updated, localDate(2026, 11, 19, 10, 0)))
        outcomes.append(expectEqual("task store: update keeps id and created",
                                    [changed.id, changed.created.description],
                                    [first.id, first.created.description]))
        outcomes.append(expectEqual("task store: update is written",
                                    try store.read(id: first.id), changed))

        // An error from the closure writes nothing.
        let before = contents(try store.fileURL(for: first.id))
        outcomes.append(expectError("task store: a closure that throws writes nothing", TaskError.invalidTransition(from: .working, to: .working)) {
            try store.update(id: first.id, now: localDate(2026, 11, 19, 11, 0)) { task in
                try task.start()
            }
        })
        outcomes.append(expectEqual("task store: the file is unchanged after a refused update",
                                    contents(try store.fileURL(for: first.id)), before))

        try store.delete(id: second.id)
        outcomes.append(expect("task store: delete removes the file", !exists(try store.fileURL(for: second.id))))
        outcomes.append(expectError("task store: delete of an unknown task", TaskError.unknownTask(second.id)) {
            try store.delete(id: second.id)
        })
        outcomes.append(expectError("task store: read of an unknown task", TaskError.unknownTask(second.id)) {
            try store.read(id: second.id)
        })
        return outcomes
    }
}

/// A corrupt task file is never overwritten or deleted by update.
func taskCorruptStoreChecks() throws -> [Outcome] {
    try withSandbox { base in
        let directory = base.appendingPathComponent("tasks", isDirectory: true)
        let store = TaskStore(directory: directory)
        let id = "t20261119-143200-ab12"
        let file = directory.appendingPathComponent(id + ".md")
        let text = "---\nid: \(id)\nrepo: r\nstatus: weird\ntitle: Keep me\ncreated: 2026-11-19T14:32:00Z\n"
            + "updated: 2026-11-19T14:32:00Z\n---\nkeep this body\n"
        try write(file, text)
        let before = try Data(contentsOf: file)
        var outcomes = [Outcome]()
        outcomes.append(expectError("task corrupt: update refuses the file", TaskError.corruptFile(id + ".md")) {
            try store.update(id: id, now: localDate(2026, 11, 19, 12, 0)) { $0.title = "Overwritten" }
        })
        outcomes.append(expect("task corrupt: update leaves the file byte for byte",
                               (try? Data(contentsOf: file)) == before))
        outcomes.append(expect("task corrupt: delete still removes a corrupt file by request",
                               { do { try store.delete(id: id); return true } catch { return false } }()))
        return outcomes
    }
}

/// Ids from outside are checked before any path is built: a hostile id touches no file.
func taskIDSafetyChecks() throws -> [Outcome] {
    try withSandbox { base in
        let directory = base.appendingPathComponent("tasks", isDirectory: true)
        let store = TaskStore(directory: directory)
        try write(directory.appendingPathComponent("t20261119-143200-ab12.md"), "keep")
        try write(base.appendingPathComponent("x.md"), "outside")
        let hostile = ["../x", "a/b", "", "T20261119-143200-ab12", "a.b", "a b", "a\u{301}",
                       String(repeating: "a", count: 65)]
        var outcomes = [Outcome]()
        let namesBefore = try directoryNames(directory)
        let outsideBefore = contents(base.appendingPathComponent("x.md"))
        for id in hostile {
            let label = "\"\(id.prefix(12))\""
            outcomes.append(expectError("task id: \(label) refused by read", TaskError.invalidID(id)) { try store.read(id: id) })
            outcomes.append(expectError("task id: \(label) refused by fileURL", TaskError.invalidID(id)) { try store.fileURL(for: id) })
            outcomes.append(expectError("task id: \(label) refused by delete", TaskError.invalidID(id)) { try store.delete(id: id) })
            outcomes.append(expectError("task id: \(label) refused by update", TaskError.invalidID(id)) {
                try store.update(id: id, now: Date()) { $0.title = "x" }
            })
        }
        outcomes.append(expectEqual("task id: no hostile id touched the folder", try directoryNames(directory), namesBefore))
        outcomes.append(expectEqual("task id: nothing outside the folder changed",
                                    contents(base.appendingPathComponent("x.md")), outsideBefore))
        outcomes.append(expect("task id: 64 characters are a valid id", TaskID.isValid(String(repeating: "a", count: 64))))
        outcomes.append(expect("task id: a normal id is valid", TaskID.isValid("t20261119-143200-ab12")))
        return outcomes
    }
}

/// Generated ids: the shape, the local time, and uniqueness in one folder.
func taskIDGenerationChecks() throws -> [Outcome] {
    try withSandbox { base in
        let store = TaskStore(directory: base.appendingPathComponent("tasks", isDirectory: true))
        let now = localDate(2026, 11, 19, 14, 32)
        var ids = [String]()
        for _ in 0..<60 {
            ids.append(try store.create(repoID: "r", title: "t", now: now).id)
        }
        var outcomes = [Outcome]()
        outcomes.append(expectEqual("task id: 60 creates in one second give 60 distinct ids", Set(ids).count, 60))
        let shaped = ids.allSatisfy { id in
            let bytes = Array(id.utf8)
            guard bytes.count == 21, bytes[0] == UInt8(ascii: "t"), bytes[9] == UInt8(ascii: "-"),
                  bytes[16] == UInt8(ascii: "-") else { return false }
            let digits = Array(bytes[1..<9]) + Array(bytes[10..<16])
            let hex = bytes[17..<21]
            return digits.allSatisfy { $0 >= 48 && $0 <= 57 }
                && hex.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 97 && $0 <= 102) }
        }
        outcomes.append(expect("task id: every id is t + yyyyMMdd-HHmmss + - + 4 lowercase hex", shaped, "ids were \(ids.prefix(3))"))
        outcomes.append(expect("task id: the time part is the local time of now",
                               ids.allSatisfy { $0.hasPrefix("t20261119-143200-") }))
        return outcomes
    }
}
