import Foundation

public enum VoiceNoteSaveError: Error, Equatable {
    case unexpectedNoteName(String)
    case emptyLine
}

public enum VoiceNoteSaver {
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

    private static func appendToNote(_ id: String, line: String, section: String, in folder: NotesFolder) throws {
        let text = try folder.read(id)
        try folder.write(id, text: NoteAppend.appending(line: line, toSection: section, in: text))
    }
}

extension VoiceFilingProposal {
    public static func fallback(transcript: String) -> VoiceFilingProposal {
        let oneLine = transcript.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return VoiceFilingProposal(repoID: nil, section: "To do", isNewSection: true, line: "- " + oneLine, target: .note("notes"))
    }
}
