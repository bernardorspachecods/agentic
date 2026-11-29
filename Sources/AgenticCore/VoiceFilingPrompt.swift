import Foundation

/// The request sent to the local model for a spoken idea, the JSON schema of its answer, and the
/// reading of that answer into a `VoiceFilingProposal`. Pure: no network, no files.
public enum VoiceFilingPrompt {
    /// The prompt for `transcript`, with one line per repository in `repos`.
    public static func text(transcript: String, repos: [VoiceFilingRepo]) -> String {
        let halves = template().components(separatedBy: "<transcript>")
        let head = (halves.first ?? "").replacingOccurrences(of: "<repo lines>", with: repoLines(repos))
        let tail = halves.count > 1 ? halves[1] : ""
        return head + transcript + tail
    }

    /// The JSON schema of the model's answer: `repo` is one of the repo names or "inbox".
    public static func schema(for repos: [VoiceFilingRepo]) -> [String: Any] {
        let names: [String] = repos.map(\.name) + ["inbox"]
        let properties: [String: Any] = [
            "repo": ["type": "string", "enum": names] as [String: Any],
            "section": ["type": "string"] as [String: Any],
            "new_section": ["type": "boolean"] as [String: Any],
            "line": ["type": "string"] as [String: Any],
        ]
        return [
            "type": "object",
            "properties": properties,
            "required": ["repo", "section", "new_section", "line"],
        ]
    }

    /// The proposal for the model's JSON answer. See the rules on `VoiceFilingProposal`.
    public static func proposal(fromModelJSON json: String, repos: [VoiceFilingRepo]) throws -> VoiceFilingProposal {
        guard let data = json.data(using: .utf8),
              let answer = try? JSONDecoder().decode(Answer.self, from: data) else {
            throw VoiceFilingError.badModelAnswer
        }
        let repoName = answer.repo?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let target = repoName.lowercased() == "inbox" ? nil : repos.first {
            $0.name.caseInsensitiveCompare(repoName) == .orderedSame
        }
        let section = sectionChoice(answer.section ?? "", in: target)
        return VoiceFilingProposal(
            repoID: target?.id,
            section: section.name,
            isNewSection: section.isNew,
            line: try noteLine(answer.line ?? "")
        )
    }

    // MARK: - Private

    /// The answer as the model writes it; every field is optional so a partial answer still reads.
    private struct Answer: Decodable {
        let repo: String?
        let section: String?
        let line: String?
    }

    private static func template() -> String {
        """
        You file a spoken idea into the owner's notes. Each repository has one notes file with these sections:
        <repo lines>

        Rules:
        - repo: the repository the idea is about. Use "inbox" if it fits none.
        - section: an existing section of that repo when one fits; otherwise a short new section name and new_section=true.
        - line: the idea condensed into one Markdown line. Use "- [ ] " for something to do, "- " otherwise.
          Keep the owner's meaning and every detail; drop filler and framing ("olha", "lembrei-me", "tenho de", "era fixe", "remind me to", "hum").
          Do not add anything they did not say.
        - Examples:
          "olha no hub tenho de meter o SLA editável" -> desmor-hub, to do list, "- [ ] meter SLA editável"
          "remind me to read the Choi 2019 paper again" -> data-science, Papers to look, "- Choi et al. (2019): read again"
        - Write the line in the language the owner spoke. If Portuguese, write Portuguese from Portugal, never Brazilian Portuguese (ecrã not tela, ficheiro not arquivo, correr not rodar, telemóvel not celular, tu not você).

        Spoken idea (transcribed): "<transcript>"
        """
    }

    private static func repoLines(_ repos: [VoiceFilingRepo]) -> String {
        repos.map { repo in
            "- \(repo.name): \(repo.about) Sections: \(jsonArray(repo.sections))"
        }.joined(separator: "\n")
    }

    private static func jsonArray(_ values: [String]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: values, options: [.withoutEscapingSlashes]),
              let text = String(data: data, encoding: .utf8) else { return "[]" }
        return text
    }

    /// The section to use: an existing one matched ignoring case and `#`/spaces, otherwise the model's
    /// name as new. A repo without sections always gets "To do"; so does an empty name.
    private static func sectionChoice(_ modelSection: String, in target: VoiceFilingRepo?)
        -> (name: String, isNew: Bool) {
        let wanted = VoiceFilingCatalog.cleanSection(modelSection)
        let existing = target?.sections ?? []
        if target != nil && existing.isEmpty || wanted.isEmpty {
            return ("To do", true)
        }
        if let match = existing.first(where: {
            VoiceFilingCatalog.cleanSection($0).caseInsensitiveCompare(wanted) == .orderedSame
        }) {
            return (match, false)
        }
        return (wanted, true)
    }

    /// One line, starting with "- ". Newlines become spaces; a line with no text after "-" or "- [ ]" throws.
    private static func noteLine(_ modelLine: String) throws -> String {
        let flat = modelLine.split(whereSeparator: \.isNewline).joined(separator: " ")
        let trimmed = flat.trimmingCharacters(in: .whitespaces)
        var bare = trimmed.hasPrefix("-") ? String(trimmed.dropFirst()) : trimmed
        bare = bare.trimmingCharacters(in: .whitespaces)
        if bare.hasPrefix("[ ]") { bare = String(bare.dropFirst(3)).trimmingCharacters(in: .whitespaces) }
        guard !bare.isEmpty else { throw VoiceFilingError.emptyLine }
        return trimmed.hasPrefix("- ") ? trimmed : "- " + trimmed
    }
}
