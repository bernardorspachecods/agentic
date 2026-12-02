import Foundation

public enum BacklogWriteError: Error, Equatable {
    case invalidFile
    case unsafeFile
    case unreadableFile
    case entryChanged
    case invalidTitle
    case invalidBody
}

public enum BacklogWriter {
    private static let appendFile = "backlog.md"
    private static let newFileHeader = "# Backlog\n\n"

    @discardableResult
    public static func append(repoRoot: URL, title: String, body: String) throws -> BacklogEntry {
        let cleanTitle = try validTitle(title)
        let cleanBody = normalizedBody(body)
        let url = repoRoot.appendingPathComponent(appendFile)
        let base = try currentText(at: url) ?? newFileHeader
        let section = "### \(cleanTitle)\n" + (cleanBody.isEmpty ? "" : "\n\(cleanBody)\n")
        let updated = joined(base, section)
        let before = BacklogParser.entries(markdown: base, file: appendFile)
        let entries = BacklogParser.entries(markdown: updated, file: appendFile)
        guard entries.count == before.count + 1, let entry = entries.last,
              entry.heading == cleanTitle, entry.body == cleanBody else {
            throw BacklogWriteError.invalidBody
        }
        try Data(updated.utf8).write(to: url, options: .atomic)
        return entry
    }

    @discardableResult
    public static func update(
        repoRoot: URL, entry: BacklogEntry, title: String, body: String
    ) throws -> BacklogEntry {
        guard BacklogReader.relativePaths.contains(entry.file) else { throw BacklogWriteError.invalidFile }
        let cleanTitle = try validTitle(title)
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

    private static func validTitle(_ title: String) throws -> String {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty, !cleanTitle.contains("\n"), !cleanTitle.contains("\r") else {
            throw BacklogWriteError.invalidTitle
        }
        guard BacklogParser.entries(markdown: "### \(cleanTitle)", file: appendFile).first?.heading == cleanTitle else {
            throw BacklogWriteError.invalidTitle
        }
        return cleanTitle
    }

    private static func currentText(at url: URL) throws -> String? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) else {
            return nil
        }
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw BacklogWriteError.unsafeFile
        }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            throw BacklogWriteError.unreadableFile
        }
        return text
    }

    private static func joined(_ base: String, _ section: String) -> String {
        if base.isEmpty || base.hasSuffix("\n\n") { return base + section }
        if base.hasSuffix("\n") { return base + "\n" + section }
        return base + "\n\n" + section
    }

    private static func normalizedBody(_ body: String) -> String {
        let lines = body.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        let blank = { (line: String) in line.trimmingCharacters(in: .whitespaces).isEmpty }
        guard let first = lines.firstIndex(where: { !blank($0) }),
              let last = lines.lastIndex(where: { !blank($0) }) else { return "" }
        return lines[first...last].joined(separator: "\n")
    }
}
