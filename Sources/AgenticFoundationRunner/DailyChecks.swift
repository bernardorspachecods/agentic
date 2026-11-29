import Foundation
import AgenticCore

/// The agentic repository is the first repo, in list order, whose folder is named `agentic`.
func dailyLocationChecks() -> [Outcome] {
    func repo(_ id: String, _ path: String) -> Repo {
        Repo(id: id, name: id, path: path)
    }
    var outcomes = [Outcome]()

    let single = [repo("tool", "/work/tool"), repo("app", "/work/agentic")]
    outcomes.append(expectEqual("daily location: a repo named agentic matches",
                                DailyLocation.agenticRepo(in: single)?.id, "app"))

    let mixedCase = [repo("tool", "/work/tool"), repo("app", "/work/Agentic")]
    outcomes.append(expectEqual("daily location: the match ignores case",
                                DailyLocation.agenticRepo(in: mixedCase)?.id, "app"))

    let two = [repo("first", "/one/agentic"), repo("second", "/two/agentic")]
    outcomes.append(expectEqual("daily location: the first of two matches wins",
                                DailyLocation.agenticRepo(in: two)?.id, "first"))

    let none = [repo("tool", "/work/tool"), repo("near", "/work/agentic-tools"), repo("nested", "/work/agentic/sub")]
    outcomes.append(expectEqual("daily location: no match gives nil",
                                DailyLocation.agenticRepo(in: none)?.id, nil))
    outcomes.append(expectEqual("daily location: no repos gives nil",
                                DailyLocation.agenticRepo(in: [])?.id, nil))

    let fileURL = DailyLocation.fileURL(for: repo("app", "/work/agentic"))
    outcomes.append(expectEqual("daily location: the file is daily.md at the repo root",
                                fileURL.path, "/work/agentic/daily.md"))
    return outcomes
}

/// The Daily file reads as nil when missing, is created by a write, and refuses a missing folder.
func dailyFileChecks() throws -> [Outcome] {
    try withSandbox { base in
        let root = base.appendingPathComponent("agentic", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = DailyFile(url: root.appendingPathComponent(DailyLocation.fileName))
        var outcomes = [Outcome]()

        outcomes.append(expectEqual("daily file: a missing file reads as nil", try file.read(), nil))
        outcomes.append(expectEqual("daily file: a missing file has a nil stamp", file.stamp(), nil))

        try file.write("# Monday\nfirst\n")
        outcomes.append(expect("daily file: a write creates the file", exists(file.url)))
        outcomes.append(expectEqual("daily file: read returns what was written",
                                    try file.read(), "# Monday\nfirst\n"))
        outcomes.append(expect("daily file: a written file has a stamp", file.stamp() != nil))

        try setModified(file.url, localDate(2026, 3, 2, 9, 30))
        outcomes.append(expectEqual("daily file: the stamp is the modification date",
                                    file.stamp(), localDate(2026, 3, 2, 9, 30)))

        try file.write("# Tuesday\n")
        outcomes.append(expectEqual("daily file: a second write replaces the text",
                                    try file.read(), "# Tuesday\n"))

        let missingFolder = DailyFile(url: base.appendingPathComponent("never-created/daily.md"))
        do {
            try missingFolder.write("lost\n")
            outcomes.append(Outcome(name: "daily file: a write without its folder fails", failure: "write succeeded"))
        } catch {
            outcomes.append(expect("daily file: a write without its folder fails", true))
        }
        outcomes.append(expect("daily file: a failed write creates no folder",
                               !exists(base.appendingPathComponent("never-created"))))
        return outcomes
    }
}
