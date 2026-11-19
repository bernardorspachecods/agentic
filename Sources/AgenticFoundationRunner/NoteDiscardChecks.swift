import Foundation
import AgenticCore

/// `discardIfBlank`: blank and whitespace-only notes are removed, notes with content are kept,
/// and ids that cannot name a note are refused.
func discardChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("notes", isDirectory: true)
        let folder = NotesFolder(root: root, now: fixedClock(localDate(2026, 1, 2, 3, 4)))
        let empty = try folder.create()
        let spaced = try folder.create()
        try folder.write(spaced, text: " \n\t  \n")
        let filled = try folder.create()
        try folder.write(filled, text: "conteúdo")
        let secret = base.appendingPathComponent("secret.md")
        try write(secret, "")

        var outcomes = [expectEqual("discardIfBlank removes an empty note", try folder.discardIfBlank(empty), true)]
        outcomes.append(expect("the empty note file is gone", !exists(root.appendingPathComponent("\(empty).md"))))
        outcomes.append(expectEqual("discardIfBlank removes a whitespace-only note", try folder.discardIfBlank(spaced), true))
        outcomes.append(expect("the whitespace-only note file is gone", !exists(root.appendingPathComponent("\(spaced).md"))))
        outcomes.append(expectEqual("discardIfBlank keeps a note with content", try folder.discardIfBlank(filled), false))
        outcomes.append(expectEqual("the note with content keeps its text", contents(root.appendingPathComponent("\(filled).md")),
                                    "conteúdo"))
        outcomes.append(expectThrows("discardIfBlank of an unknown id throws unknownNote", .unknownNote("ghost")) {
            try folder.discardIfBlank("ghost")
        })
        outcomes.append(expectThrows("discardIfBlank of ../secret throws invalidNoteID", .invalidNoteID("../secret")) {
            try folder.discardIfBlank("../secret")
        })
        outcomes.append(expect("discardIfBlank never reached the blank file outside the root", exists(secret)))
        return outcomes
    }
}
