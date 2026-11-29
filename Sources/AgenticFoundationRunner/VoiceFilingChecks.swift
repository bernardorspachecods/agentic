import Foundation
import AgenticCore

private let filingRepos = [
    VoiceFilingRepo(id: "r1", name: "desmor-hub", about: "Hub app.", sections: ["To do", "Ideas"]),
    VoiceFilingRepo(id: "r2", name: "data-science", about: "Papers.", sections: ["Papers to look"]),
    VoiceFilingRepo(id: "r3", name: "empty", about: "Nothing yet.", sections: []),
]

/// `VoiceFilingCatalog.describe`, `headings` and `repo(for:)`: what the filing model is told about a repo.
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
        ["Top", "Papers", "Deep", "Six"]
    ))

    outcomes += withSandboxRepo { folder in
        try write(folder.appendingPathComponent("README.md"), "# Hi\n\nA repo about tests.\n")
        try write(folder.appendingPathComponent("notes.md"), "## To do\n- [ ] one\n")
        let repo = Repo(id: "abc123", name: "sample", path: folder.path)
        let described = VoiceFilingCatalog.repo(for: repo)
        return [
            expectEqual("voice filing repo reads the name and id", described.name + described.id, "sampleabc123"),
            expectEqual("voice filing repo reads the README description", described.about, "A repo about tests."),
            expectEqual("voice filing repo reads the notes sections", described.sections, ["To do"]),
            expectEqual("voice filing repo never writes", try directoryNames(folder),
                        ["README.md", "notes.md"]),
        ]
    }
    outcomes += withSandboxRepo { folder in
        let repo = Repo(id: "def456", name: "bare", path: folder.path)
        let described = VoiceFilingCatalog.repo(for: repo)
        return [
            expectEqual("voice filing repo without files has its name", described.about, "bare"),
            expectEqual("voice filing repo without notes has no sections", described.sections, []),
        ]
    }
    return outcomes
}

/// `VoiceFilingPrompt` text, schema and proposal reading.
func voiceFilingProposalChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let text = VoiceFilingPrompt.text(transcript: "olha no hub", repos: filingRepos)
    outcomes.append(expect(
        "voice filing prompt lists each repo line with its sections",
        text.contains("- desmor-hub: Hub app. Sections: [\"To do\",\"Ideas\"]")
            && text.contains("- empty: Nothing yet. Sections: []")
    ))
    outcomes.append(expect(
        "voice filing prompt quotes the transcript and keeps the rules",
        text.contains("Spoken idea (transcribed): \"olha no hub\"")
            && text.contains("never Brazilian Portuguese") && !text.contains("<repo lines>")
            && !text.contains("<transcript>")
    ))
    let schema = VoiceFilingPrompt.schema(for: filingRepos)
    let names = ((schema["properties"] as? [String: Any])?["repo"] as? [String: Any])?["enum"] as? [String]
    outcomes.append(expectEqual(
        "voice filing schema lists every repo name and inbox",
        names ?? [], ["desmor-hub", "data-science", "empty", "inbox"]
    ))
    outcomes.append(expect(
        "voice filing schema is valid JSON",
        JSONSerialization.isValidJSONObject(schema)
    ))

    let existing = json(repo: "desmor-hub", section: "to do", new: true, line: "meter SLA")
    outcomes.append(proposalCheck(
        "voice filing proposal matches an existing section ignoring case",
        existing, expected: VoiceFilingProposal(repoID: "r1", section: "To do", isNewSection: false, line: "- meter SLA")
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal keeps a new section",
        json(repo: "data-science", section: "Reading", new: true, line: "- Choi et al. (2019): read again"),
        expected: VoiceFilingProposal(repoID: "r2", section: "Reading", isNewSection: true,
                                      line: "- Choi et al. (2019): read again")
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal sends inbox to no repo",
        json(repo: "inbox", section: "Ideas", new: true, line: "- buy milk"),
        expected: VoiceFilingProposal(repoID: nil, section: "Ideas", isNewSection: true, line: "- buy milk")
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal sends an unknown repo to no repo",
        json(repo: "nowhere", section: "Ideas", new: true, line: "- buy milk"),
        expected: VoiceFilingProposal(repoID: nil, section: "Ideas", isNewSection: true, line: "- buy milk")
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal gives a repo with no sections To do",
        json(repo: "empty", section: "Some idea", new: true, line: "- x"),
        expected: VoiceFilingProposal(repoID: "r3", section: "To do", isNewSection: true, line: "- x")
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal prefixes a line without dash",
        json(repo: "desmor-hub", section: "Ideas", new: false, line: "plain text"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Ideas", isNewSection: false, line: "- plain text")
    ))
    outcomes.append(proposalCheck(
        "voice filing proposal makes a multi-line line one line",
        json(repo: "desmor-hub", section: "Ideas", new: false, line: "first\nsecond"),
        expected: VoiceFilingProposal(repoID: "r1", section: "Ideas", isNewSection: false, line: "- first second")
    ))
    outcomes.append(throwsCheck(
        "voice filing proposal rejects an empty line",
        json(repo: "desmor-hub", section: "Ideas", new: false, line: "  "), VoiceFilingError.emptyLine
    ))
    outcomes.append(throwsCheck(
        "voice filing proposal rejects a bare checkbox",
        json(repo: "desmor-hub", section: "Ideas", new: false, line: "- [ ]"), VoiceFilingError.emptyLine
    ))
    outcomes.append(throwsCheck(
        "voice filing proposal rejects malformed JSON",
        "{not json", VoiceFilingError.badModelAnswer
    ))
    return outcomes
}

private func json(repo: String, section: String, new: Bool, line: String) -> String {
    let object: [String: Any] = ["repo": repo, "section": section, "new_section": new, "line": line]
    let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    return String(decoding: data, as: UTF8.self)
}

private func proposalCheck(_ name: String, _ answer: String, expected: VoiceFilingProposal) -> Outcome {
    do {
        let actual = try VoiceFilingPrompt.proposal(fromModelJSON: answer, repos: filingRepos)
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
