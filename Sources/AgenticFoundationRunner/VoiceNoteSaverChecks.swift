import Foundation
import AgenticCore

/// `VoiceNoteSaver.save`: one line goes into `notes.md` and no other file changes.
func voiceNoteSaverChecks() throws -> [Outcome] {
    var outcomes = try voiceNoteAppendChecks()
    outcomes += try voiceNoteCreateChecks()
    outcomes += try voiceNoteRefusedChecks()
    outcomes += try voiceNoteTargetChecks()
    outcomes.append(voiceFallbackCheck())
    return outcomes
}

/// An existing `notes.md` keeps every other byte, and no other file in the root changes.
private func voiceNoteAppendChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        let existing = "# Plan\n\n## To do\n- one\n\n## Ideas\nidea\n"
        try write(root.appendingPathComponent("notes.md"), existing)
        try write(root.appendingPathComponent("notes2.md"), "second")
        try write(root.appendingPathComponent("other.txt"), "other")

        _ = try VoiceNoteSaver.save(line: "- two", section: "To do", target: .note("notes"), toRepoAt: root)
        return [
            expectEqual("an existing notes.md keeps every byte except the inserted line",
                        contents(root.appendingPathComponent("notes.md")),
                        "# Plan\n\n## To do\n- one\n- two\n\n## Ideas\nidea\n"),
            expectEqual("notes2.md is byte-for-byte unchanged",
                        contents(root.appendingPathComponent("notes2.md")), "second"),
            expectEqual("another file in the root is byte-for-byte unchanged",
                        contents(root.appendingPathComponent("other.txt")), "other"),
            expectEqual("saving adds no file to the root",
                        try directoryNames(root), ["notes.md", "notes2.md", "other.txt"]),
        ]
    }
}

/// A missing `notes.md` is created with the section and the line, and nothing else.
private func voiceNoteCreateChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        _ = try VoiceNoteSaver.save(line: "- first", section: "To do", target: .note("notes"), toRepoAt: root)
        return [
            expectEqual("a missing notes.md is created with the section and line",
                        contents(root.appendingPathComponent("notes.md")), "### To do\n- first\n"),
            expectEqual("the created notes.md is the only file",
                        try directoryNames(root), ["notes.md"]),
        ]
    }
}

/// An empty or blank line is refused before any file is touched.
private func voiceNoteRefusedChecks() throws -> [Outcome] {
    var outcomes = try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try write(root.appendingPathComponent("notes.md"), "keep\n")
        return [
            expectError("an empty line throws emptyLine", VoiceNoteSaveError.emptyLine) {
                _ = try VoiceNoteSaver.save(line: "", section: "To do", target: .note("notes"), toRepoAt: root)
            },
            expectError("a blank line throws emptyLine", VoiceNoteSaveError.emptyLine) {
                _ = try VoiceNoteSaver.save(line: " \n\t ", section: "To do", target: .note("notes"), toRepoAt: root)
            },
            expectEqual("a refused line leaves notes.md as it was",
                        contents(root.appendingPathComponent("notes.md")), "keep\n"),
        ]
    }
    outcomes += try withSandbox { base in
        let missing = base.appendingPathComponent("gone", isDirectory: true)
        return [
            expectError("an empty line throws emptyLine before a missing folder is looked at",
                        VoiceNoteSaveError.emptyLine) {
                _ = try VoiceNoteSaver.save(line: "  ", section: "To do", target: .note("notes"), toRepoAt: missing)
            },
            expect("an empty line makes no folder", !exists(missing)),
        ]
    }
    return outcomes
}

/// `VoiceFilingProposal.fallback`: the inbox, `To do`, and the transcript as one trimmed line.
private func voiceFallbackCheck() -> Outcome {
    let proposal = VoiceFilingProposal.fallback(transcript: "  first idea\n  second   line  ")
    let expected = VoiceFilingProposal(repoID: nil, section: "To do", isNewSection: true,
                                       line: "- first idea second line", target: .note("notes"))
    return expectEqual("the fallback proposal is the inbox with the transcript as one line", proposal, expected)
}

/// The other targets: a new notes file, a missing note that throws, and the Daily file.
private func voiceNoteTargetChecks() throws -> [Outcome] {
    var outcomes = try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try write(root.appendingPathComponent("notes.md"), "keep\n")
        try write(root.appendingPathComponent("other.txt"), "other")

        let created = try VoiceNoteSaver.save(line: "- n", section: "To do", target: .newNote, toRepoAt: root)
        return [
            expectEqual("a new notes file takes the next free name", created, "notes2"),
            expectEqual("a new notes file holds only the section and line",
                        contents(root.appendingPathComponent("notes2.md")), "### To do\n- n\n"),
            expectEqual("notes.md is byte-for-byte unchanged by a new notes file",
                        contents(root.appendingPathComponent("notes.md")), "keep\n"),
            expectEqual("a new notes file leaves the other files alone",
                        try directoryNames(root), ["notes.md", "notes2.md", "other.txt"]),
        ]
    }
    outcomes += try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return [
            expectError("a .note id that does not exist throws", NotesError.unknownNote("notes2")) {
                _ = try VoiceNoteSaver.save(line: "- x", section: "To do", target: .note("notes2"), toRepoAt: root)
            },
            expect("a .note id that does not exist creates nothing", try directoryNames(root).isEmpty),
        ]
    }
    outcomes += try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try write(root.appendingPathComponent("notes.md"), "keep\n")
        let name = try VoiceNoteSaver.save(line: "- x", section: "29 November > agentic", target: .daily,
                                           toRepoAt: root)
        return [
            expectEqual("the Daily missing is created and the name is daily", name, "daily"),
            expectEqual("the created Daily holds the day, the child and the line",
                        contents(root.appendingPathComponent("daily.md")),
                        "## 29 November\n### agentic\n- x\n"),
            expectEqual("notes.md is unchanged by a Daily save",
                        contents(root.appendingPathComponent("notes.md")), "keep\n"),
        ]
    }
    outcomes += try withSandbox { base in
        let root = base.appendingPathComponent("repo", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try write(root.appendingPathComponent("daily.md"), "## 29 November\n### agentic\n- a\n")
        _ = try VoiceNoteSaver.save(line: "- b", section: "30 November > agentic", target: .daily, toRepoAt: root)
        return [
            expectEqual("the Daily keeps its newest day at the top",
                        contents(root.appendingPathComponent("daily.md")),
                        "## 30 November\n### agentic\n- b\n\n## 29 November\n### agentic\n- a\n"),
        ]
    }
    return outcomes
}
