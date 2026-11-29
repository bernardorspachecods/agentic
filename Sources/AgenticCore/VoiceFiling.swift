import Foundation

/// One repository as the voice filing model sees it: its id and name, a short description and its
/// notes files in the order the model is shown them (the Daily file last, when it is included).
public struct VoiceFilingRepo: Equatable, Sendable {
    public let id: String
    public let name: String
    public let about: String
    public let files: [VoiceFilingFile]

    public init(id: String, name: String, about: String, files: [VoiceFilingFile]) {
        self.id = id
        self.name = name
        self.about = about
        self.files = files
    }
}

/// One file a voice note can go into, with the section headings it has in file order.
public struct VoiceFilingFile: Equatable, Sendable {
    public let target: VoiceFilingTarget
    public let headings: [VoiceFilingHeading]

    public init(target: VoiceFilingTarget, headings: [VoiceFilingHeading]) {
        self.target = target
        self.headings = headings
    }
}

/// A section heading of a file: its level (1 to 6) and its text without `#` and spaces at the ends.
public struct VoiceFilingHeading: Equatable, Sendable {
    public let level: Int
    public let text: String

    public init(level: Int, text: String) {
        self.level = level
        self.text = text
    }
}

/// A failure of a voice filing answer. Network failures belong to the local model client, not here.
public enum VoiceFilingError: Error, Equatable {
    /// The model's answer is not the JSON object the schema asks for.
    case badModelAnswer
    /// The answer has no text for the note line.
    case emptyLine
}

/// Where a spoken idea should go: a repository (nil for the inbox), a section and one Markdown line.
public struct VoiceFilingProposal: Equatable, Sendable {
    public let repoID: String?
    public let section: String
    public let isNewSection: Bool
    public let line: String
    /// The file of the repository the line goes into.
    public let target: VoiceFilingTarget

    public init(repoID: String?, section: String, isNewSection: Bool, line: String, target: VoiceFilingTarget) {
        self.repoID = repoID
        self.section = section
        self.isNewSection = isNewSection
        self.line = line
        self.target = target
    }
}

/// Reads what the voice filing model needs to know about a repository. Pure apart from reading the
/// repository's `README.md`, `MAP.md` and notes files; it never writes.
public enum VoiceFilingCatalog {
    /// The repository's `VoiceFilingRepo`. A missing file counts as empty: no description from it, no headings.
    /// The notes files come first, from `NotesFolder.list()`; a missing `notes` file is still listed first.
    /// The Daily file (`DailyLocation.fileName`) comes last, and only when `includesDaily`.
    public static func repo(for repo: Repo, includesDaily: Bool) -> VoiceFilingRepo {
        let folder = URL(fileURLWithPath: repo.path, isDirectory: true)
        let readme = contents(folder.appendingPathComponent("README.md"))
        let map = contents(folder.appendingPathComponent("MAP.md"))
        var files = noteFiles(in: folder)
        if includesDaily {
            let daily = contents(folder.appendingPathComponent(DailyLocation.fileName)) ?? ""
            files.append(VoiceFilingFile(target: .daily, headings: headings(in: daily)))
        }
        return VoiceFilingRepo(
            id: repo.id, name: repo.name,
            about: describe(readme: readme, map: map, name: repo.name),
            files: files
        )
    }

    /// The first paragraph of `README.md` that is not a heading, a badge or image line and not blank,
    /// on one line with Markdown links reduced to their text and cut at 300 characters. Else the
    /// `description:` of the front matter of `MAP.md`. Else `name`.
    public static func describe(readme: String?, map: String?, name: String) -> String {
        if let paragraph = firstParagraph(readme ?? ""), !paragraph.isEmpty {
            return String(paragraph.prefix(300))
        }
        if let description = frontMatterDescription(map ?? ""), !description.isEmpty {
            return description
        }
        return name
    }

    /// The section headings (`#` to `######`) of a notes file in file order, cleaned by `cleanSection`.
    /// Lines between fence lines (starting with ``` or ~~~, as `NoteAppend` reads them) are never headings. Empty headings are skipped.
    public static func headings(in notesText: String) -> [VoiceFilingHeading] {
        var inFence = false
        var result = [VoiceFilingHeading]()
        for line in notesText.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            if line.hasPrefix("```") || line.hasPrefix("~~~") {
                inFence.toggle()
                continue
            }
            guard !inFence, let heading = headingLine(String(line)), !heading.text.isEmpty else { continue }
            result.append(heading)
        }
        return result
    }

    /// A section name with surrounding whitespace and `#` characters removed. Used for headings and for
    /// comparing a model's section with the existing ones.
    static func cleanSection(_ text: String) -> String {
        text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "#")))
    }

    // MARK: - Private

    /// The notes files of `root` in the order `NotesFolder.list()` gives, with `notes` first when it is missing.
    private static func noteFiles(in root: URL) -> [VoiceFilingFile] {
        let folder = NotesFolder(root: root, scheme: .repoNotes)
        let ids = ((try? folder.list()) ?? []).map(\.id)
        let ordered = ids.contains("notes") ? ids : ["notes"] + ids
        return ordered.map { id in
            VoiceFilingFile(target: .note(id), headings: headings(in: (try? folder.read(id)) ?? ""))
        }
    }

    private static func contents(_ url: URL) -> String? {
        try? String(contentsOf: url, encoding: .utf8)
    }

    private static func headingLine(_ line: String) -> VoiceFilingHeading? {
        let hashes = line.prefix { $0 == "#" }.count
        guard (1...6).contains(hashes) else { return nil }
        let rest = line.dropFirst(hashes)
        guard rest.isEmpty || rest.first == " " else { return nil }
        return VoiceFilingHeading(level: hashes, text: cleanSection(String(rest)))
    }

    private static func firstParagraph(_ readme: String) -> String? {
        var lines = [String]()
        for raw in readme.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            let skip = line.isEmpty || line.hasPrefix("#") || line.hasPrefix("![") || line.hasPrefix("[![")
            if skip {
                if !lines.isEmpty { break }
                continue
            }
            lines.append(line)
        }
        guard !lines.isEmpty else { return nil }
        return plainText(lines.joined(separator: " "))
    }

    /// Removes images and reduces Markdown links to their text.
    private static func plainText(_ markdown: String) -> String {
        let withoutImages = markdown.replacingOccurrences(
            of: #"!\[[^\]]*\]\([^)]*\)"#, with: "", options: .regularExpression
        )
        let linksReduced = withoutImages.replacingOccurrences(
            of: #"\[([^\]]*)\]\([^)]*\)"#, with: "$1", options: .regularExpression
        )
        return linksReduced.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The `description:` value between the first two `---` lines, quotes removed.
    private static func frontMatterDescription(_ map: String) -> String? {
        let lines = map.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard lines.first == "---", let close = lines.dropFirst().firstIndex(of: "---") else { return nil }
        for line in lines[1..<close] where line.hasPrefix("description:") {
            let value = line.dropFirst("description:".count).trimmingCharacters(in: .whitespaces)
            return value.trimmingCharacters(in: CharacterSet(charactersIn: "\"'").union(.whitespaces))
        }
        return nil
    }
}
