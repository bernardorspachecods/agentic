import Foundation
import AgenticCore

/// `BkfLocator` (the user's folder first, then the two Homebrew-style folders) and `LoginShellPath`
/// with a recording fake: the exact command, the success line, and every fallback.
func bkfLocatorChecks() throws -> [Outcome] {
    try withSandbox { base in
        let plain = base.appendingPathComponent("not-executable")
        try write(plain, "text")
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: plain.path)
        let folder = base.appendingPathComponent("a-folder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let missing = base.appendingPathComponent("missing-bkf").path
        let fallback = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Sample/home/.local/bin"
        let shellRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: "noise\n/opt/x/bin:/usr/bin\n", stderr: "") }
        let shellValue = LoginShellPath.read(environment: ["SHELL": "/bin/sh", "PATH": "/x"], runner: shellRecorder, home: "/Sample/home")
        let shellCall = shellRecorder.calls.first
        let unsetRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: "/usr/bin\n", stderr: "") }
        _ = LoginShellPath.read(environment: [:], runner: unsetRecorder, home: "/Sample/home")
        let timingOut = BkfRecorder { _ in throw ProcessTimedOut() }
        let failing = BkfRecorder { _ in ProcessResult(status: 1, stdout: "/x/bin\n", stderr: "") }
        let empty = BkfRecorder { _ in ProcessResult(status: 0, stdout: " \n\n", stderr: "") }
        let missingShell = BkfRecorder { _ in ProcessResult(status: 0, stdout: "/x", stderr: "") }
        let timedValue = LoginShellPath.read(environment: ["SHELL": "/bin/sh"], runner: timingOut, home: "/Sample/home")
        let failedValue = LoginShellPath.read(environment: ["SHELL": "/bin/sh"], runner: failing, home: "/Sample/home")
        let emptyValue = LoginShellPath.read(environment: ["SHELL": "/bin/sh"], runner: empty, home: "/Sample/home")
        let missingValue = LoginShellPath.read(environment: ["SHELL": "/missing/shell"], runner: missingShell, home: "/Sample/home")
        return [
            expectEqual("bkf locator: candidates, the user's folder first",
                        BkfLocator.candidates(home: "/Sample/home"),
                        ["/Sample/home/.local/bin/bkf", "/opt/homebrew/bin/bkf", "/usr/local/bin/bkf"]),
            expectEqual("bkf locator: first runnable candidate wins",
                        BkfLocator.find(candidates: [missing, plain.path, folder.path, "/bin/sh", "/usr/bin/env"])?.path,
                        "/bin/sh"),
            expect("bkf locator: nothing runnable gives nil",
                   BkfLocator.find(candidates: [missing, plain.path, folder.path]) == nil,
                   "a candidate was returned"),
            expectEqual("login path: the login shell runs with the exact arguments",
                        shellCall?.arguments, ["-l", "-c", "printf %s \"$PATH\""]),
            expectEqual("login path: the configured shell is the executable", shellCall?.executable.path, "/bin/sh"),
            expectEqual("login path: the read has a 5 second timeout", shellCall?.timeout, 5),
            expectEqual("login path: the last non-empty line is the path", shellValue, "/opt/x/bin:/usr/bin"),
            expectEqual("login path: an unset SHELL uses zsh",
                        unsetRecorder.calls.first?.executable.path, "/bin/zsh"),
            expectEqual("login path: a timeout gives the fallback", timedValue, fallback),
            expectEqual("login path: a non-zero status gives the fallback", failedValue, fallback),
            expectEqual("login path: empty output gives the fallback", emptyValue, fallback),
            expectEqual("login path: a missing shell gives the fallback with no process",
                        missingValue, fallback),
            expectEqual("login path: the missing shell starts no process", missingShell.calls.count, 0),
            expectEqual("login path: the fallback lists the usual folders and ~/.local/bin",
                        LoginShellPath.fallback(home: "/Sample/home"), fallback),
        ]
    }
}
