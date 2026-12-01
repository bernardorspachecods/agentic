import Foundation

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

public struct VoiceFilingFile: Equatable, Sendable {
    public let target: VoiceFilingTarget
    public let headings: [VoiceFilingHeading]

    public init(target: VoiceFilingTarget, headings: [VoiceFilingHeading]) {
        self.target = target
        self.headings = headings
    }
}

public struct VoiceFilingHeading: Equatable, Sendable {
    public let level: Int
    public let text: String

    public init(level: Int, text: String) {
        self.level = level
        self.text = text
    }
}

public enum VoiceFilingError: Error, Equatable {
    case badModelAnswer
    case emptyLine
}

public struct VoiceFilingProposal: Equatable, Sendable {
    public let repoID: String?
    public let section: String
    public let isNewSection: Bool
    public let line: String
    public let target: VoiceFilingTarget

    public init(repoID: String?, section: String, isNewSection: Bool, line: String, target: VoiceFilingTarget) {
        self.repoID = repoID
        self.section = section
        self.isNewSection = isNewSection
        self.line = line
        self.target = target
    }
}

public enum VoiceFilingCatalog {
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

    public static func describe(readme: String?, map: String?, name: String) -> String {
        if let paragraph = firstParagraph(readme ?? ""), !paragraph.isEmpty {
            return String(paragraph.prefix(300))
        }
        if let description = frontMatterDescription(map ?? ""), !description.isEmpty {
            return description
        }
        return name
    }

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

    static func cleanSection(_ text: String) -> String {
        text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "#")))
    }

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

    private static func plainText(_ markdown: String) -> String {
        let withoutImages = markdown.replacingOccurrences(
            of: #"!\[[^\]]*\]\([^)]*\)"#, with: "", options: .regularExpression
        )
        let linksReduced = withoutImages.replacingOccurrences(
            of: #"\[([^\]]*)\]\([^)]*\)"#, with: "$1", options: .regularExpression
        )
        return linksReduced.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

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
