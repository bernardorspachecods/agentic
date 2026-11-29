import Foundation

extension VoiceFilingRepo {
    /// Every heading of `target` as a section path: its text, or `Parent > Child` for a heading nested
    /// under an earlier heading of a lower level (only two levels: the nearest such parent and the heading).
    /// Empty when the repository has no such file.
    public func sectionNames(of target: VoiceFilingTarget) -> [String] {
        let headings = files.first { $0.target == target }?.headings ?? []
        var names = [String]()
        var stack = [VoiceFilingHeading]()
        for heading in headings {
            while let top = stack.last, top.level >= heading.level {
                stack.removeLast()
            }
            names.append(stack.last.map { "\($0.text) > \(heading.text)" } ?? heading.text)
            stack.append(heading)
        }
        return names
    }

    /// True when `section` names one of `sectionNames(of: target)`. The section is compared trimmed, with
    /// `#` and spaces removed at the ends of each part, ignoring case; parts are split at the first `>`.
    public func exists(section: String, in target: VoiceFilingTarget) -> Bool {
        let wanted = Self.normalizedSection(section)
        return sectionNames(of: target).contains {
            Self.normalizedSection($0).caseInsensitiveCompare(wanted) == .orderedSame
        }
    }

    /// The section with each part cleaned and the parts joined with ` > `: the form used to compare sections.
    static func normalizedSection(_ section: String) -> String {
        section
            .split(separator: ">", maxSplits: 1, omittingEmptySubsequences: false)
            .map { VoiceFilingCatalog.cleanSection(String($0)) }
            .joined(separator: " > ")
    }
}
