import Foundation

/// A failure of saving a voice note line into a repository's notes or Daily file.
public enum VoiceNoteSaveError: Error, Equatable {
    /// The notes file was created under a name other than `notes`, so the app cannot write it.
    case unexpectedNoteName(String)
    /// The line is empty or only whitespace; nothing is written.
    case emptyLine
}

/// Appends one line to one section of a file a voice note can go into: a repository's notes files or its Daily file.
/// Touches no other file.
public enum VoiceNoteSaver {
    /// Adds `line` to `section` in the file `target` names, and returns the name of the file written
    /// (`notes`, `notes3`, ... or `daily`). The line is checked before any file is touched. Each file is read
    /// again just before the write, so an edit made meanwhile is kept.
    ///
    /// `.note("notes")` is created when missing. Any other `.note` id must exist. `.newNote` creates the next
    /// free notes file and writes only the section and line. `.daily` appends to `DailyLocation.fileName` at
    /// `root`, creating it when missing, and puts a new `## day` at the top.
    public static func save(line: String, section: String, target: VoiceFilingTarget,
                            toRepoAt root: URL) throws -> String {
        guard !line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw VoiceNoteSaveError.emptyLine
        }
        let folder = NotesFolder(root: root, scheme: .repoNotes)
        switch target {
        case .note(let id):
            if id == "notes" {
                try ensureNotesFile(in: folder)
            }
            try appendToNote(id, line: line, section: section, in: folder)
            return id
        case .newNote:
            let id = try folder.create()
            try folder.write(id, text: NoteAppend.appending(line: line, toSection: section, in: ""))
            return id
        case .daily:
            let file = DailyFile(url: root.appendingPathComponent(DailyLocation.fileName))
            let text = try file.read() ?? ""
            try file.write(NoteAppend.appending(line: line, toSection: section, in: text, newParentAtTop: true))
            return "daily"
        }
    }

    /// Creates `notes` when it is missing. Creation must give that name, or the app cannot write it.
    private static func ensureNotesFile(in folder: NotesFolder) throws {
        do {
            _ = try folder.read("notes")
        } catch NotesError.unknownNote {
            let created = try folder.create()
            guard created == "notes" else {
                throw VoiceNoteSaveError.unexpectedNoteName(created)
            }
        }
    }

    /// Reads the note again and writes it back with the line added.
    private static func appendToNote(_ id: String, line: String, section: String, in folder: NotesFolder) throws {
        let text = try folder.read(id)
        try folder.write(id, text: NoteAppend.appending(line: line, toSection: section, in: text))
    }
}

extension VoiceFilingProposal {
    /// The proposal used when no model answers: the inbox, a `To do` section and the transcript as one line.
    public static func fallback(transcript: String) -> VoiceFilingProposal {
        let oneLine = transcript.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return VoiceFilingProposal(repoID: nil, section: "To do", isNewSection: true, line: "- " + oneLine, target: .note("notes"))
    }
}
