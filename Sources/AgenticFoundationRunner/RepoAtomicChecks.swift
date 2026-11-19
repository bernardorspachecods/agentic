import Foundation
import AgenticCore

/// Writes replace the list atomically: after each write the folder holds only the list file.
func repoAtomicChecks() throws -> [Outcome] {
    try withSandbox { base in
        let folder = base.appendingPathComponent("store", isDirectory: true)
        let file = folder.appendingPathComponent("repos.json")
        let store = RepoStore(file: file)
        var outcomes = [Outcome]()
        for name in ["First", "Second"] {
            let dir = base.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try store.add(path: dir.path)
            outcomes.append(expectEqual("atomic write after add \(name): only the list file is in its folder",
                                        try directoryNames(folder), ["repos.json"]))
        }
        let text = contents(file) ?? ""
        outcomes.append(expect("the list file is pretty-printed, one repo field per line",
                               text.split(separator: "\n").count > 4, "text was \(text)"))
        outcomes.append(expect("the default list file is in Agentic/repos.json",
                               RepoStore.defaultURL.path.hasSuffix("/Agentic/repos.json")))
        return outcomes
    }
}
