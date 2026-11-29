import Foundation

/// A failure of saving a voice note line into a repository's `notes.md`.
public enum VoiceNoteSaveError: Error, Equatable {
    /// The notes file was created under a name other than `notes`, so the app cannot write it.
    case unexpectedNoteName(String)
    /// The line is empty or only whitespace; nothing is written.
    case emptyLine
}

/// Appends one line to one section of a repository's `notes.md`. Touches no other file.
public enum VoiceNoteSaver {
    /// Adds `line` to `section` in the repository's `notes.md`, creating the file when it is missing.
    /// The line is checked before any file is touched. The file is read again just before the write,
    /// so an edit made meanwhile is kept.
    public static func save(line: String, section: String, toRepoAt root: URL) throws {
        guard !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw VoiceNoteSaveError.emptyLine
        }
        let folder = NotesFolder(root: root, scheme: .repoNotes)
        do {
            _ = try folder.read("notes")
        } catch NotesError.unknownNote {
            let created = try folder.create()
            guard created == "notes" else {
                throw VoiceNoteSaveError.unexpectedNoteName(created)
            }
        }
        let text = try folder.read("notes")
        try folder.write("notes", text: NoteAppend.appending(line: line, toSection: section, in: text))
    }
}

extension VoiceFilingProposal {
    /// The proposal used when no model answers: the inbox, a `To do` section and the transcript as one line.
    public static func fallback(transcript: String) -> VoiceFilingProposal {
        let oneLine = transcript.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return VoiceFilingProposal(repoID: nil, section: "To do", isNewSection: true, line: "- " + oneLine)
    }
}
