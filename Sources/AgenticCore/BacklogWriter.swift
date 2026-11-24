import Foundation

/// Errors that keep a backlog edit from changing a file the reader would not accept or an entry that moved.
public enum BacklogWriteError: Error, Equatable {
    case invalidFile
    case unsafeFile
    case unreadableFile
    case entryChanged
    case invalidTitle
}

/// Writes one backlog section while leaving all text outside the section intact.
public enum BacklogWriter {
    /// Replaces an entry only when its heading and body still match the entry the user opened.
    @discardableResult
    public static func update(
        repoRoot: URL, entry: BacklogEntry, title: String, body: String
    ) throws -> BacklogEntry {
        guard BacklogReader.relativePaths.contains(entry.file) else { throw BacklogWriteError.invalidFile }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanTitle.contains("\n"), !cleanTitle.contains("\r") else {
            throw BacklogWriteError.invalidTitle
        }
        guard BacklogParser.entries(markdown: "### \(cleanTitle)", file: entry.file).first?.heading == cleanTitle else {
            throw BacklogWriteError.invalidTitle
        }
        let url = repoRoot.appendingPathComponent(entry.file)
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              attributes[.type] as? FileAttributeType == .typeRegular else {
            throw BacklogWriteError.unsafeFile
        }
        guard let original = try? String(contentsOf: url, encoding: .utf8) else {
            throw BacklogWriteError.unreadableFile
        }
        guard let index = BacklogParser.entries(markdown: original, file: entry.file).firstIndex(of: entry) else {
            throw BacklogWriteError.entryChanged
        }
        // Re-read immediately before replacing, so an edit made while the save was being prepared is retained.
        guard let latestAttributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              latestAttributes[.type] as? FileAttributeType == .typeRegular else {
            throw BacklogWriteError.unsafeFile
        }
        guard let latest = try? String(contentsOf: url, encoding: .utf8) else {
            throw BacklogWriteError.unreadableFile
        }
        let updated = try BacklogParser.replacing(markdown: latest, entry: entry, title: cleanTitle, body: body)
        try Data(updated.utf8).write(to: url, options: .atomic)
        let entries = BacklogParser.entries(markdown: updated, file: entry.file)
        guard entries.indices.contains(index), entries[index].heading == cleanTitle,
              entries[index].body == normalizedBody(body) else {
            throw BacklogWriteError.entryChanged
        }
        return entries[index]
    }

    private static func normalizedBody(_ body: String) -> String {
        let lines = body.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        let blank = { (line: String) in line.trimmingCharacters(in: .whitespaces).isEmpty }
        guard let first = lines.firstIndex(where: { !blank($0) }),
              let last = lines.lastIndex(where: { !blank($0) }) else { return "" }
        return lines[first...last].joined(separator: "\n")
    }
}
