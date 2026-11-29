import Foundation
import AgenticCore

private let filingRepos = [
    VoiceFilingRepo(id: "r1", name: "desmor-hub", about: "Hub app.", files: [
        VoiceFilingFile(target: .note("notes"), headings: filingHeadings([(2, "To do"), (2, "Ideas")])),
        VoiceFilingFile(target: .note("notes2"), headings: filingHeadings([(2, "Later")])),
        VoiceFilingFile(target: .daily, headings: filingHeadings([(2, "29 November"), (3, "agentic")])),
    ]),
    VoiceFilingRepo(id: "r2", name: "data-science", about: "Papers.", files: [
        VoiceFilingFile(target: .note("notes"), headings: filingHeadings([(2, "Papers to look")])),
    ]),
    VoiceFilingRepo(id: "r3", name: "empty", about: "Nothing yet.", files: [
        VoiceFilingFile(target: .note("notes"), headings: []),
    ]),
]

private func filingHeadings(_ pairs: [(Int, String)]) -> [VoiceFilingHeading] {
    pairs.map { VoiceFilingHeading(level: $0.0, text: $0.1) }
}

/// `VoiceFilingCatalog.describe`, `headings` and `repo(for:includesDaily:)`: what the filing model is told about a repo.
func voiceFilingCatalogChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let readme = """
    # Title

    ![badge](https://example.com/b.svg)
    [![ci](https://example.com/ci.svg)](https://example.com/ci)

    A tool for [notes](https://example.com) and
    tasks.

    Second paragraph.
    """
    outcomes.append(expectEqual(
        "voice filing describe skips headings, badges and blank lines",
        VoiceFilingCatalog.describe(readme: readme, map: nil, name: "x"),
        "A tool for notes and tasks."
    ))
    outcomes.append(expectEqual(
        "voice filing describe takes the description from MAP.md front matter",
        VoiceFilingCatalog.describe(readme: nil, map: "---\ndescription: \"Maps the thing.\"\n---\n# Map", name: "x"),
        "Maps the thing."
    ))
    outcomes.append(expectEqual(
        "voice filing describe falls back to the name",
        VoiceFilingCatalog.describe(readme: nil, map: nil, name: "repo-name"),
        "repo-name"
    ))
    let long = VoiceFilingCatalog.describe(readme: String(repeating: "a", count: 400), map: nil, name: "x")
    outcomes.append(expectEqual("voice filing describe cuts at 300 characters", long.count, 300))

    let notes = """
    # Top
    ## Papers
    ### Deep ###
    ```
    # not a heading
    ```
    ####### seven hashes
    #no space
    ###### Six
    """
    outcomes.append(expectEqual(
        "voice filing headings keep mixed levels, trim and skip fenced lines",
        VoiceFilingCatalog.headings(in: notes),
        filingHeadings([(1, "Top"), (2, "Papers"), (3, "Deep"), (6, "Six")])
    ))
    outcomes += withSandboxRepo { folder in
        try write(folder.appendingPathComponent("README.md"), "# Hi\n\nA repo about tests.\n")
        try write(folder.appendingPathComponent("notes.md"), "## To do\n- [ ] one\n")
        let repo = Repo(id: "abc123", name: "sample", path: folder.path)
        let described = VoiceFilingCatalog.repo(for: repo, includesDaily: false)
        return [
            expectEqual("voice filing repo reads the name and id", described.name + described.id, "sampleabc123"),
            expectEqual("voice filing repo reads the README description", described.about, "A repo about tests."),
            expectEqual("voice filing repo reads the notes headings", described.files,
                        [VoiceFilingFile(target: .note("notes"), headings: filingHeadings([(2, "To do")]))]),
            expectEqual("voice filing repo never writes", try directoryNames(folder),
                        ["README.md", "notes.md"]),
        ]
    }
    outcomes += withSandboxRepo { folder in
        let repo = Repo(id: "def456", name: "bare", path: folder.path)
        let described = VoiceFilingCatalog.repo(for: repo, includesDaily: false)
        return [
            expectEqual("voice filing repo without files has its name", described.about, "bare"),
            expectEqual("voice filing repo without notes still lists notes first with no headings",
                        described.files, [VoiceFilingFile(target: .note("notes"), headings: [])]),
            expectEqual("voice filing repo without notes never creates a file", try directoryNames(folder), []),
        ]
    }
    outcomes += voiceFilingFileListChecks()
    return outcomes
}

/// The notes files in `NotesFolder.list()` order with `notes` first when missing, and the Daily file only when included.
private func voiceFilingFileListChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    outcomes += withSandboxRepo { folder in
        try write(folder.appendingPathComponent("notes2.md"), "# Two\n")
        try write(folder.appendingPathComponent("notes10.md"), "# Ten\n")
        try write(folder.appendingPathComponent("notes3.md"), "# Three\n")
        let repo = Repo(id: "m1", name: "missing", path: folder.path)
        let described = VoiceFilingCatalog.repo(for: repo, includesDaily: false)
        return [
            expectEqual("voice filing files list notes first even when missing, then the others in list order",
                        described.files.map(\.target),
                        [.note("notes"), .note("notes2"), .note("notes3"), .note("notes10")]),
            expectEqual("voice filing files read the headings of a note without notes",
                        described.files.last?.headings, filingHeadings([(1, "Ten")])),
        ]
    }
    outcomes += withSandboxRepo { folder in
        try write(folder.appendingPathComponent("notes.md"), "## First\n")
        try write(folder.appendingPathComponent("daily.md"), "## 29 November\n### agentic\n")
        let repo = Repo(id: "d1", name: "with-daily", path: folder.path)
        let without = VoiceFilingCatalog.repo(for: repo, includesDaily: false)
        let with = VoiceFilingCatalog.repo(for: repo, includesDaily: true)
        return [
            expectEqual("voice filing files leave out the daily file without includesDaily",
                        without.files.map(\.target), [.note("notes")]),
            expectEqual("voice filing files add the daily file last with includesDaily",
                        with.files.map(\.target), [.note("notes"), .daily]),
            expectEqual("voice filing daily headings are read from daily.md",
                        with.files.last?.headings,
                        filingHeadings([(2, "29 November"), (3, "agentic")])),
        ]
    }
    outcomes += withSandboxRepo { folder in
        let repo = Repo(id: "d2", name: "no-daily-file", path: folder.path)
        let described = VoiceFilingCatalog.repo(for: repo, includesDaily: true)
        return [
            expectEqual("voice filing a missing daily file counts as no headings",
                        described.files.last, VoiceFilingFile(target: .daily, headings: [])),
        ]
    }
    return outcomes
}

/// `VoiceFilingRepo.sectionNames(of:)` and `exists(section:in:)`: paths, two levels, and the comparison rules.
func voiceFilingSectionChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let repo = VoiceFilingRepo(id: "s1", name: "sections", about: "x", files: [
        VoiceFilingFile(target: .daily, headings: filingHeadings([
            (2, "29 November"), (3, "agentic"), (3, "data"), (2, "Ideas"), (4, "deep"), (1, "Top"),
        ])),
        VoiceFilingFile(target: .note("notes"), headings: filingHeadings([(1, "A"), (2, "B"), (3, "C"), (4, "D")])),
    ])
    outcomes.append(expectEqual(
        "voice filing section names give one level, two levels and a deeper heading under its nearest parent",
        repo.sectionNames(of: .daily),
        ["29 November", "29 November > agentic", "29 November > data", "Ideas", "Ideas > deep", "Top"]
    ))
    outcomes.append(expectEqual(
        "voice filing section names keep only the nearest parent, never a grandparent",
        repo.sectionNames(of: .note("notes")), ["A", "A > B", "B > C", "C > D"]
    ))
    outcomes.append(expectEqual(
        "voice filing section names are empty for a file the repo does not have",
        repo.sectionNames(of: .note("notes2")), []
    ))
    outcomes.append(expect(
        "voice filing exists ignores case and surrounding # and spaces",
        repo.exists(section: "#29 november >AGENTIC#", in: .daily) && repo.exists(section: "ideas", in: .daily)
    ))
    outcomes.append(expect(
        "voice filing exists needs the full path of a nested section",
        !repo.exists(section: "agentic", in: .daily) && !repo.exists(section: "Ideas", in: .note("notes"))
    ))
    outcomes.append(expect(
        "voice filing exists is false for a section the file does not have",
        !repo.exists(section: "Missing", in: .daily)
    ))
    return outcomes
}

/// `VoiceFilingPrompt` text, schema and proposal reading.
func voiceFilingProposalChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let text = VoiceFilingPrompt.text(transcript: "olha no hub", repos: filingRepos, today: "29 November")
    outcomes.append(expect(
        "voice filing prompt lists each repo line with its files and headings",
        text.contains("- desmor-hub: Hub app.\n  - file \"notes\" = notes.md, headings: [\"## To do\",\"## Ideas\"]")
            && text.contains("  - file \"daily\" = daily.md (the owner's day log), headings: [\"## 29 November\",\"### agentic\"]")
            && text.contains("- empty: Nothing yet.\n  - file \"notes\" = notes.md, headings: []")
    ))
    outcomes.append(expect(
        "voice filing prompt quotes the transcript, names today and keeps the rules",
        text.contains("Spoken idea (transcribed): \"olha no hub\"") && text.contains("Today is 29 November.")
            && text.contains("never Brazilian Portuguese") && text.contains("What they say about the place always wins.")
            && !text.contains("{{") && !text.contains("<repo lines>")
    ))
    let schema = VoiceFilingPrompt.schema(for: filingRepos)
    let properties = schema["properties"] as? [String: Any]
    let names = (properties?["repo"] as? [String: Any])?["enum"] as? [String]
    outcomes.append(expectEqual(
        "voice filing schema lists every repo name and inbox",
        names ?? [], ["desmor-hub", "data-science", "empty", "inbox"]
    ))
    let fileNames = (properties?["file"] as? [String: Any])?["enum"] as? [String]
    outcomes.append(expectEqual(
        "voice filing schema lists every file once, then new",
        fileNames ?? [], ["notes", "notes2", "daily", "new"]
    ))
    outcomes.append(expectEqual(
        "voice filing schema requires the file",
        schema["required"] as? [String] ?? [], ["repo", "file", "section", "new_section", "line"]
    ))
    outcomes.append(expect("voice filing schema is valid JSON", JSONSerialization.isValidJSONObject(schema)))
    outcomes += voiceFilingProposalSectionChecks()
    outcomes += voiceFilingProposalFileChecks()
    outcomes += voiceFilingSectionChecks()
    outcomes += voiceFilingRevisionChecks()
    return outcomes
}

/// Sections of a proposal: existing spelling, new names, empty names, and `isNewSection` from the catalog.
private func voiceFilingProposalSectionChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    outcomes.append(proposalCheck(
        "voice filing proposal matches an existing section ignoring case",
        json(repo: "desmor-hub", file: "notes", section: "to do", new: true, line: "meter SLA"),
        expected: VoiceFilingProposal(repoID: "r1", section: "To do", isNewSection: false,
                                      line: "- meter SLA", target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal keeps a new section",
        json(repo: "data-science", file: "notes", section: "Reading", new: true, line: "- Choi et al. (2019): read again"),
        expected: VoiceFilingProposal(repoID: "r2", section: "Reading", isNewSection: true,
                                      line: "- Choi et al. (2019): read again", target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal takes isNewSection from the catalog, not the model",
        json(repo: "data-science", file: "notes", section: "Papers to look", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r2", section: "Papers to look", isNewSection: false,
                                      line: "- x", target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal says a section is new when the model says it is not",
        json(repo: "data-science", file: "notes", section: "Reading", new: false, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r2", section: "Reading", isNewSection: true,
                                      line: "- x", target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal sends inbox to no repo",
        json(repo: "inbox", file: "notes", section: "Ideas", new: true, line: "- buy milk"),
        expected: VoiceFilingProposal(repoID: nil, section: "Ideas", isNewSection: true, line: "- buy milk",
                                      target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal sends an unknown repo to no repo",
        json(repo: "nowhere", file: "notes", section: "Ideas", new: true, line: "- buy milk"),
        expected: VoiceFilingProposal(repoID: nil, section: "Ideas", isNewSection: true, line: "- buy milk",
                                      target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal keeps the section the owner named in a repo with no sections",
        json(repo: "empty", file: "notes", section: "Some idea", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r3", section: "Some idea", isNewSection: true,
                                      line: "- x", target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal gives an empty section To do",
        json(repo: "empty", file: "notes", section: "  ", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r3", section: "To do", isNewSection: true, line: "- x",
                                      target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal gives an empty section of an existing repo To do, as it exists",
        json(repo: "desmor-hub", file: "notes", section: "", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r1", section: "To do", isNewSection: false, line: "- x",
                                      target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal reads a nested section with the existing spelling",
        json(repo: "desmor-hub", file: "daily", section: "29 november>AGENTIC", new: true, line: "- rever"),
        expected: VoiceFilingProposal(repoID: "r1", section: "29 November > agentic", isNewSection: false,
                                      line: "- rever", target: .daily)
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal prefixes a line without dash",
        json(repo: "desmor-hub", file: "notes", section: "Ideas", new: false, line: "plain text"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Ideas", isNewSection: false,
                                      line: "- plain text", target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal makes a multi-line line one line",
        json(repo: "desmor-hub", file: "notes", section: "Ideas", new: false, line: "first\nsecond"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Ideas", isNewSection: false,
                                      line: "- first second", target: .note("notes"))
    ))
    outcomes.append(throwsCheck(
        "voice filing proposal rejects an empty line",
        json(repo: "desmor-hub", file: "notes", section: "Ideas", new: false, line: "  "), VoiceFilingError.emptyLine
    ))
    outcomes.append(throwsCheck(
        "voice filing proposal rejects a bare checkbox",
        json(repo: "desmor-hub", file: "notes", section: "Ideas", new: false, line: "- [ ]"), VoiceFilingError.emptyLine
    ))
    outcomes.append(throwsCheck(
        "voice filing proposal rejects malformed JSON",
        "{not json", VoiceFilingError.badModelAnswer
    ))
    return outcomes
}

/// The file of a proposal: `new`, a real target of the repo, and anything else as `notes`.
private func voiceFilingProposalFileChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    outcomes.append(proposalCheck(
        "voice filing proposal maps new to a new notes file, with its section new",
        json(repo: "desmor-hub", file: "new", section: "To do", new: false, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r1", section: "To do", isNewSection: true, line: "- x", target: .newNote)
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal maps a real second notes file",
        json(repo: "desmor-hub", file: "notes2", section: "Later", new: false, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Later", isNewSection: false, line: "- x",
                                      target: .note("notes2"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal says a section is new in a file that does not have it",
        json(repo: "desmor-hub", file: "notes2", section: "Ideas", new: false, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Ideas", isNewSection: true, line: "- x",
                                      target: .note("notes2"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal maps daily to the daily file of a repo that has it",
        json(repo: "desmor-hub", file: "daily", section: "29 November > agentic", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r1", section: "29 November > agentic", isNewSection: false,
                                      line: "- x", target: .daily)
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal maps daily for another repo to the daily file of the repo that has it",
        json(repo: "data-science", file: "daily", section: "29 november>AGENTIC", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r2", section: "29 November > agentic", isNewSection: false,
                                      line: "- x", target: .daily)
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal maps inbox daily to the daily file of the repo that has it",
        json(repo: "inbox", file: "daily", section: "29 November > agentic", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: nil, section: "29 November > agentic", isNewSection: false,
                                      line: "- x", target: .daily)
    ))
    let noDaily = filingRepos.map { repo in
        VoiceFilingRepo(id: repo.id, name: repo.name, about: repo.about,
                        files: repo.files.filter { $0.target != .daily })
    }
    outcomes.append(proposalCheck(
        "voice filing proposal maps daily to notes when no repo has a daily file",
        json(repo: "data-science", file: "daily", section: "Reading", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r2", section: "Reading", isNewSection: true, line: "- x",
                                      target: .note("notes")),
        repos: noDaily
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal maps an unknown file to notes",
        json(repo: "desmor-hub", file: "notes9", section: "Ideas", new: false, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Ideas", isNewSection: false, line: "- x",
                                      target: .note("notes"))
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal maps new to notes when there is no repo",
        json(repo: "inbox", file: "new", section: "Ideas", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: nil, section: "Ideas", isNewSection: true, line: "- x",
                                      target: .note("notes"))
    ))
    return outcomes
}

/// The revision request: the draft as JSON with the repo name, and the owner's correction; and the day title.
func voiceFilingRevisionChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let proposal = VoiceFilingProposal(repoID: "r1", section: "To do", isNewSection: false,
                                       line: "- meter SLA", target: .note("notes"))
    let revision = VoiceFilingPrompt.revisionText(
        proposal: proposal, instruction: "mete na secção Ideias", repos: filingRepos, today: "29 November"
    )
    outcomes.append(expect(
        "voice filing revision carries the draft JSON with the repo name and the correction",
        revision.contains(#"{"file":"notes","line":"- meter SLA","new_section":false,"repo":"desmor-hub","section":"To do"}"#)
            && revision.contains("The owner's correction (spoken or typed): \"mete na secção Ideias\"")
            && revision.contains("Today is 29 November.") && !revision.contains("{{")
    ))
    outcomes.append(expect(
        "voice filing revision keeps the rules of the filing request",
        revision.contains("What they say about the place always wins.")
            && revision.contains("Return the whole proposal again with the correction applied.")
            && !revision.contains("Spoken idea (transcribed)")
    ))
    let inbox = VoiceFilingProposal(repoID: nil, section: "Ideas", isNewSection: true, line: "- buy milk",
                                    target: .note("notes"))
    let inboxRevision = VoiceFilingPrompt.revisionText(
        proposal: inbox, instruction: "no hub", repos: filingRepos, today: "29 November"
    )
    outcomes.append(expect(
        "voice filing revision names the inbox when the proposal has no repo",
        inboxRevision.contains(#""repo":"inbox""#)
    ))
    outcomes.append(expectEqual(
        "voice filing day title is the day and the English month name",
        VoiceFilingPrompt.dayTitle(for: localDate(2026, 11, 29, 12, 0)), "29 November"
    ))
    outcomes.append(expectEqual(
        "voice filing day title has no leading zero on a single digit day",
        VoiceFilingPrompt.dayTitle(for: localDate(2026, 3, 5, 12, 0)), "5 March"
    ))
    return outcomes
}

private func json(repo: String, file: String, section: String, new: Bool, line: String) -> String {
    let object: [String: Any] = ["repo": repo, "file": file, "section": section, "new_section": new, "line": line]
    let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    return String(decoding: data, as: UTF8.self)
}

private func proposalCheck(_ name: String, _ answer: String, expected: VoiceFilingProposal,
                           repos: [VoiceFilingRepo] = filingRepos) -> Outcome {
    do {
        let actual = try VoiceFilingPrompt.proposal(fromModelJSON: answer, repos: repos)
        return expectEqual(name, actual, expected)
    } catch {
        return Outcome(name: name, failure: "threw \(error)")
    }
}

private func throwsCheck(_ name: String, _ answer: String, _ expected: VoiceFilingError) -> Outcome {
    expectError(name, expected) {
        try VoiceFilingPrompt.proposal(fromModelJSON: answer, repos: filingRepos)
    }
}

/// A fresh folder for one repo, removed afterwards; never the real repos.
private func withSandboxRepo(_ body: (URL) throws -> [Outcome]) -> [Outcome] {
    do {
        return try withSandbox { base in
            let folder = base.appendingPathComponent("repo", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return try body(folder)
        }
    } catch {
        return [Outcome(name: "voice filing repo sandbox", failure: "threw \(error)")]
    }
}
