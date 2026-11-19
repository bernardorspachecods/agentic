import Foundation
import AgenticCore

/// A list file that cannot be decoded throws on every operation and keeps its exact bytes.
func repoCorruptChecks() throws -> [Outcome] {
    try withSandbox { base in
        let dir = base.appendingPathComponent("Alpha", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = base.appendingPathComponent("store/repos.json")
        var outcomes = [Outcome]()
        let damagedFiles = [("not JSON", "{ not a repo list"), ("wrong shape", #"{"repos": 3}"#)]
        for (label, damaged) in damagedFiles {
            try write(file, damaged)
            let before = try Data(contentsOf: file)
            let store = RepoStore(file: file)
            outcomes.append(expectRepoThrows("corrupt (\(label)): list throws corruptFile", .corruptFile(file)) {
                try store.list()
            })
            outcomes.append(expectRepoThrows("corrupt (\(label)): add throws corruptFile", .corruptFile(file)) {
                try store.add(path: dir.path)
            })
            outcomes.append(expectRepoThrows("corrupt (\(label)): rename throws corruptFile", .corruptFile(file)) {
                try store.rename(id: "any", to: "X")
            })
            outcomes.append(expectRepoThrows("corrupt (\(label)): remove throws corruptFile", .corruptFile(file)) {
                try store.remove(id: "any")
            })
            let after = try Data(contentsOf: file)
            outcomes.append(expect("corrupt (\(label)): the file is byte-identical after every attempt",
                                   after == before, "the bytes changed"))
        }
        return outcomes
    }
}
