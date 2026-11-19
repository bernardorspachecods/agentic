import Foundation
import AgenticCore

/// `TmuxLocator.find`: the first runnable candidate wins; files, directories and missing paths do not count.
func tmuxLocatorChecks() throws -> [Outcome] {
    try withSandbox { base in
        let plain = base.appendingPathComponent("not-executable")
        try write(plain, "text")
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: plain.path)
        let folder = base.appendingPathComponent("a-folder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let missing = base.appendingPathComponent("missing-tmux").path
        return [
            expectEqual("tmux locator: default candidates in order",
                        TmuxLocator.candidates,
                        ["/opt/homebrew/bin/tmux", "/usr/local/bin/tmux", "/usr/bin/tmux"]),
            expectEqual("tmux locator: first runnable candidate wins",
                        TmuxLocator.find(candidates: [missing, plain.path, folder.path, "/bin/sh", "/usr/bin/env"])?.path,
                        "/bin/sh"),
            expect("tmux locator: nothing runnable gives nil",
                   TmuxLocator.find(candidates: [missing, plain.path, folder.path]) == nil,
                   "a candidate was returned"),
            expect("tmux locator: a non-executable file is not runnable",
                   !TmuxLocator.isRunnableFile(plain), "the text file counted as runnable"),
            expect("tmux locator: a directory is not runnable",
                   !TmuxLocator.isRunnableFile(folder), "the folder counted as runnable"),
        ]
    }
}
