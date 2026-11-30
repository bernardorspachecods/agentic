import Foundation
import AgenticCore

/// `NotesFolder.create(excluding:)`: the excluded id is never chosen, even when its file is gone, and every other id is
/// chosen as before.
func excludedIDChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let repo = NotesFolder(root: root, scheme: .repoNotes)

        var outcomes = [expectEqual("create skips an excluded repo note name whose file is gone",
                                    try repo.create(excluding: "notes"), "notes2")]
        outcomes.append(expect("the excluded repo note name gets no file", !exists(root.appendingPathComponent("notes.md"))))
        outcomes.append(expectEqual("create skips the excluded name and the name taken by a note",
                                    try repo.create(excluding: "notes"), "notes3"))
        outcomes.append(expectEqual("create without an excluded id takes the first free name, the excluded one included",
                                    try repo.create(), "notes"))

        let stamped = NotesFolder(root: base.appendingPathComponent("stamped", isDirectory: true),
                                  now: fixedClock(localDate(2026, 1, 2, 3, 4)))
        outcomes.append(expectEqual("create skips an excluded timestamp that is free",
                                    try stamped.create(excluding: "2026-01-02-0304"), "2026-01-02-0304-2"))
        outcomes.append(expectEqual("create takes the timestamp when nothing is excluded",
                                    try stamped.create(), "2026-01-02-0304"))
        return outcomes
    }
}
