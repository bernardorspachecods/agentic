import Foundation

public enum HeadingRepo {
    private struct Heading {
        let level: Int
        let title: Substring
    }

    private struct Fence {
        let marker: Character
        let length: Int
        let rest: Substring

        init?(_ line: Substring) {
            guard let marker = line.first, marker == "`" || marker == "~" else { return nil }
            let run = line.prefix { $0 == marker }
            guard run.count >= 3 else { return nil }
            self.marker = marker
            length = run.count
            rest = line.dropFirst(run.count)
        }

        var opens: Bool { marker == "~" || !rest.contains("`") }

        func closes(_ open: Fence) -> Bool {
            marker == open.marker && length >= open.length && rest.allSatisfy(\.isWhitespace)
        }
    }

    public static func match(in text: String, at location: Int, repos: [Repo]) -> Repo? {
        openHeadings(in: text, at: location).reversed().lazy.compactMap { named($0.title, in: repos) }.first
    }

    private static func openHeadings(in text: String, at location: Int) -> [Heading] {
        var open = [Heading]()
        var fence: Fence?
        var start = 0
        for units in text.utf16.split(separator: 10, omittingEmptySubsequences: false) {
            guard start <= location else { break }
            start += units.count + 1
            guard let line = unindented(Substring(units)) else { continue }
            if let current = fence {
                if Fence(line)?.closes(current) == true { fence = nil }
            } else if let opening = Fence(line), opening.opens {
                fence = opening
            } else if let heading = heading(line) {
                open.removeAll { $0.level >= heading.level }
                open.append(heading)
            }
        }
        return open
    }

    private static func unindented(_ line: Substring) -> Substring? {
        let indent = line.prefix { $0 == " " }.count
        return indent <= 3 ? line.dropFirst(indent) : nil
    }

    private static func heading(_ line: Substring) -> Heading? {
        let level = line.prefix { $0 == "#" }.count
        let rest = line.dropFirst(level)
        guard (1...6).contains(level), rest.first == " " || rest.first == "\t" else { return nil }
        return Heading(level: level, title: rest)
    }

    private static func named(_ title: Substring, in repos: [Repo]) -> Repo? {
        let wanted = key(title)
        guard !wanted.isEmpty else { return nil }
        if let exact = repos.first(where: { key($0.name[...]) == wanted }) { return exact }
        let byFirstWord = repos.filter { repo in
            repo.name.split { "-_ ".contains($0) }.first.map(key) == wanted
        }
        return byFirstWord.count == 1 ? byFirstWord.first : nil
    }

    private static func key(_ name: Substring) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
