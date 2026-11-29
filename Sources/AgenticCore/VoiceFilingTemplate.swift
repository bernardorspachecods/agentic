import Foundation

/// The texts of the voice filing requests (`prompt-v2.md`, tested) and the catalog lines the model reads.
/// Placeholders: `{{TODAY}}`, `{{CATALOG}}`, `{{TRANSCRIPT}}`, `{{DRAFT_JSON}}`, `{{INSTRUCTION}}`.
enum VoiceFilingTemplate {
    /// The opening and the rules, shared by the filing and the revision request.
    static let common = """
        You file a spoken idea into the owner's notes. Today is {{TODAY}}. The repositories, their notes files and each file's headings:
        {{CATALOG}}

        Rules:
        - The owner may say where the note goes ("no daily", "num ficheiro novo", "na secção X", "numa secção nova chamada Y", "in notes2"). What they say about the place always wins. Never put those words in the line.
        - repo: the repository the idea is about. Use "inbox" if it fits none.
        - file: one of that repo's files listed above, "new" only when the owner asks for a new notes file, "daily" only when the owner mentions the daily (dia, daily, hoje no daily). Otherwise "notes".
        - section: never empty. An existing heading text of that file when one fits (without the #); otherwise a short new name, in the language the owner spoke, and new_section=true. A section inside another is written "Parent > Child". In a "new" file every section is new.
          In "daily", a note goes under today's date and the repository's name: "{{TODAY}} > <repo>".
        - line: the idea condensed into one Markdown line. Use "- [ ] " for something to do, "- " otherwise.
          Keep the owner's meaning and every detail; drop filler and framing ("olha", "lembrei-me", "tenho de", "era fixe", "remind me to", "hum").
          Do not add anything they did not say.
        - Write the line in the language the owner spoke. If Portuguese, write Portuguese from Portugal, never Brazilian Portuguese (ecrã not tela, ficheiro not arquivo, correr not rodar, telemóvel not celular, tu not você).
        """

    /// The examples and the spoken idea, closing the filing request.
    static let examples = """

        Examples:
          "olha no hub tenho de meter o SLA editável" -> desmor-hub, notes, to do list, "- [ ] meter SLA editável"
          "remind me to read the Choi 2019 paper again" -> data-science, notes, Papers to look, "- Choi et al. (2019): read again"
          "no daily, sobre o agentic: rever o painel" -> agentic, daily, "{{TODAY}} > agentic", "- rever o painel"
          "no hub, numa secção nova chamada Ideias: modo escuro" -> desmor-hub, notes, Ideias (new), "- modo escuro"

        Spoken idea (transcribed): "{{TRANSCRIPT}}"
        """

    /// The current proposal and the correction, closing the revision request.
    static let revisionTail = """


        The current proposal is:
        {{DRAFT_JSON}}
        The owner's correction (spoken or typed): "{{INSTRUCTION}}"
        Return the whole proposal again with the correction applied. Change only what the correction asks; keep everything else as it is.
        """

    /// One line per repository, then one line per file of it, as `prompt-v2.md` shows them.
    static func catalogLines(_ repos: [VoiceFilingRepo]) -> String {
        repos.flatMap { repo -> [String] in
            ["- \(repo.name): \(repo.about)"] + repo.files.map { file in
                let location = file.target == .daily
                    ? "daily.md (the owner's day log)"
                    : "\(file.target.modelValue).md"
                return "  - file \"\(file.target.modelValue)\" = \(location), headings: \(jsonArray(headingLines(file)))"
            }
        }.joined(separator: "\n")
    }

    /// Each heading of `file` with its `#`s, e.g. `### to do list`.
    private static func headingLines(_ file: VoiceFilingFile) -> [String] {
        file.headings.map { String(repeating: "#", count: $0.level) + " " + $0.text }
    }

    private static func jsonArray(_ values: [String]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: values, options: [.withoutEscapingSlashes]),
              let text = String(data: data, encoding: .utf8) else { return "[]" }
        return text
    }
}
