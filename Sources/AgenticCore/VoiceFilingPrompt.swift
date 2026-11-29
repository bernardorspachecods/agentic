import Foundation

/// The requests sent to the local model for a spoken idea or a correction of its proposal, the JSON schema
/// of the answer, and the reading of that answer into a `VoiceFilingProposal`. Pure: no network, no files.
/// The texts are in `VoiceFilingTemplate`.
public enum VoiceFilingPrompt {
    /// The prompt for `transcript`, with the day title `today` and the catalog of `repos`.
    public static func text(transcript: String, repos: [VoiceFilingRepo], today: String) -> String {
        let filled = fill(VoiceFilingTemplate.common + VoiceFilingTemplate.examples, repos: repos, today: today)
        return filled.replacingOccurrences(of: "{{TRANSCRIPT}}", with: transcript)
    }

    /// The prompt that asks the model to apply `instruction` to `proposal` and answer the whole proposal again.
    public static func revisionText(
        proposal: VoiceFilingProposal, instruction: String, repos: [VoiceFilingRepo], today: String
    ) -> String {
        let filled = fill(VoiceFilingTemplate.common + VoiceFilingTemplate.revisionTail, repos: repos, today: today)
        return filled
            .replacingOccurrences(of: "{{DRAFT_JSON}}", with: draftJSON(proposal, repos: repos))
            .replacingOccurrences(of: "{{INSTRUCTION}}", with: instruction)
    }

    /// The day title of `date` as `daily.md` writes its days: `d MMMM` in English, e.g. `29 November`.
    public static func dayTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMMM"
        return formatter.string(from: date)
    }

    /// The JSON schema of the model's answer: `repo` is one of the repo names or "inbox", `file` one of the
    /// files' model values or "new".
    public static func schema(for repos: [VoiceFilingRepo]) -> [String: Any] {
        let names: [String] = repos.map(\.name) + ["inbox"]
        let files = uniqueValues(
            repos.flatMap { $0.files.map { $0.target.modelValue } } + [VoiceFilingTarget.newNote.modelValue]
        )
        let properties: [String: Any] = [
            "repo": ["type": "string", "enum": names] as [String: Any],
            "file": ["type": "string", "enum": files] as [String: Any],
            "section": ["type": "string"] as [String: Any],
            "new_section": ["type": "boolean"] as [String: Any],
            "line": ["type": "string"] as [String: Any],
        ]
        return [
            "type": "object",
            "properties": properties,
            "required": ["repo", "file", "section", "new_section", "line"],
        ]
    }

    /// The proposal for the model's JSON answer. See the rules on `VoiceFilingProposal`.
    public static func proposal(fromModelJSON json: String, repos: [VoiceFilingRepo]) throws -> VoiceFilingProposal {
        guard let data = json.data(using: .utf8),
              let answer = try? JSONDecoder().decode(Answer.self, from: data) else {
            throw VoiceFilingError.badModelAnswer
        }
        let repoName = answer.repo?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let repo = repoName.lowercased() == "inbox" ? nil : repos.first {
            $0.name.caseInsensitiveCompare(repoName) == .orderedSame
        }
        // The Daily file is one file, owned by the repo that has it: whatever repo was chosen, it goes there.
        let dailyOwner = repos.first { repo in repo.files.contains { $0.target == .daily } }
        let wantsDaily = answer.file?.trimmingCharacters(in: .whitespacesAndNewlines) == VoiceFilingTarget.daily.modelValue
        let target = wantsDaily && dailyOwner != nil ? .daily : fileTarget(answer.file, in: repo)
        let sectionRepo = target == .daily ? dailyOwner : repo
        let section = sectionChoice(answer.section ?? "", in: sectionRepo, target: target)
        return VoiceFilingProposal(
            repoID: repo?.id,
            section: section.name,
            isNewSection: section.isNew,
            line: try noteLine(answer.line ?? ""),
            target: target
        )
    }

    // MARK: - Private

    /// The answer as the model writes it; every field is optional so a partial answer still reads.
    private struct Answer: Decodable {
        let repo: String?
        let file: String?
        let section: String?
        let line: String?
    }

    private static func fill(_ template: String, repos: [VoiceFilingRepo], today: String) -> String {
        template
            .replacingOccurrences(of: "{{TODAY}}", with: today)
            .replacingOccurrences(of: "{{CATALOG}}", with: VoiceFilingTemplate.catalogLines(repos))
    }

    /// The draft as the revision prompt shows it: the repo's name (`inbox` for none) and the schema's fields.
    private static func draftJSON(_ proposal: VoiceFilingProposal, repos: [VoiceFilingRepo]) -> String {
        let repoName = repos.first { $0.id == proposal.repoID }?.name ?? "inbox"
        let object: [String: Any] = [
            "repo": repoName,
            "file": proposal.target.modelValue,
            "section": proposal.section,
            "new_section": proposal.isNewSection,
            "line": proposal.line,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes]),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    /// The file the model named when it is one of the repo's files; `new` for a new notes file; else `notes`.
    private static func fileTarget(_ value: String?, in repo: VoiceFilingRepo?) -> VoiceFilingTarget {
        guard let repo else { return .note("notes") }
        let wanted = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if wanted == VoiceFilingTarget.newNote.modelValue { return .newNote }
        return repo.files.map(\.target).first { $0.modelValue == wanted } ?? .note("notes")
    }

    /// The section to use: an existing one of the file matched ignoring case, spelled as it is; otherwise
    /// the model's name as new. An empty name is "To do".
    private static func sectionChoice(_ modelSection: String, in repo: VoiceFilingRepo?, target: VoiceFilingTarget)
        -> (name: String, isNew: Bool) {
        let cleaned = VoiceFilingCatalog.cleanSection(modelSection)
        let wanted = cleaned.isEmpty ? "To do" : cleaned
        guard let repo, repo.exists(section: wanted, in: target) else {
            return (wanted, true)
        }
        let key = VoiceFilingRepo.normalizedSection(wanted)
        let existing = repo.sectionNames(of: target).first {
            VoiceFilingRepo.normalizedSection($0).caseInsensitiveCompare(key) == .orderedSame
        }
        return (existing ?? wanted, false)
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

    private static func uniqueValues(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }
}
