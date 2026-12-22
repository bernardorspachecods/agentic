import Foundation
import AgenticCore

func noteCreateTextChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("notes", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let folder = NotesFolder(root: root, scheme: .repoNotes)

        let written = try folder.create(text: "# Ideia\nCorpo\n")
        var outcomes = [expectEqual("create writes the text into the new note",
                                    contents(folder.fileURL(for: written)), "# Ideia\nCorpo\n")]

        let blank = try folder.create(text: " \n\t")
        outcomes.append(expectEqual("create with a blank text makes an empty note",
                                    contents(folder.fileURL(for: blank)), ""))

        let excluded = try folder.create(text: "Texto", excluding: "notes3")
        outcomes.append(expectEqual("create skips an excluded id that is otherwise the next free one",
                                    excluded, "notes4"))
        outcomes.append(expect("the excluded id gets no file", !exists(folder.fileURL(for: "notes3"))))
        outcomes.append(expectEqual("the text of the note after an excluded id is written",
                                    contents(folder.fileURL(for: excluded)), "Texto"))
        return outcomes
    }
}
