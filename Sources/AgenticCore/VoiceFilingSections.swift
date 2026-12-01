import Foundation

extension VoiceFilingRepo {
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

    public func exists(section: String, in target: VoiceFilingTarget) -> Bool {
        let wanted = Self.normalizedSection(section)
        return sectionNames(of: target).contains {
            Self.normalizedSection($0).caseInsensitiveCompare(wanted) == .orderedSame
        }
    }

    static func normalizedSection(_ section: String) -> String {
        section
            .split(separator: ">", maxSplits: 1, omittingEmptySubsequences: false)
            .map { VoiceFilingCatalog.cleanSection(String($0)) }
            .joined(separator: " > ")
    }
}
