import Foundation
import AgenticCore

func keepAwakeDecisionChecks() -> [Outcome] {
    func awake(_ mode: KeepAwakeMode, _ working: Int) -> Bool {
        KeepAwake.isAwake(mode: mode, workingCount: working)
    }
    return [
        expectEqual("keep awake: never is off with no working task", awake(.never, 0), false),
        expectEqual("keep awake: never is off with working tasks", awake(.never, 3), false),
        expectEqual("keep awake: always is on with no working task", awake(.always, 0), true),
        expectEqual("keep awake: always is on with working tasks", awake(.always, 3), true),
        expectEqual("keep awake: while working is off with no working task", awake(.whileWorking, 0), false),
        expectEqual("keep awake: while working is on with one working task", awake(.whileWorking, 1), true),
        expectEqual("keep awake: while working is on with several working tasks", awake(.whileWorking, 5), true),
        expectEqual("keep awake: a negative count never holds while working", awake(.whileWorking, -1), false),
        expectEqual("keep awake: only while working reads the sessions",
                    KeepAwakeMode.allCases.filter(\.readsSessions), [.whileWorking]),
    ]
}

func keepAwakeModeChecks() -> [Outcome] {
    [
        expectEqual("keep awake mode: default is never", KeepAwakeMode.default, .never),
        expectEqual("keep awake mode: nothing stored gives the default", KeepAwakeMode(stored: nil), .never),
        expectEqual("keep awake mode: an unknown stored value gives the default",
                    KeepAwakeMode(stored: "sometimes"), .never),
        expectEqual("keep awake mode: an empty stored value gives the default",
                    KeepAwakeMode(stored: ""), .never),
        expectEqual("keep awake mode: always is read from its stored text",
                    KeepAwakeMode(stored: "always"), .always),
        expectEqual("keep awake mode: while working is read from its stored text",
                    KeepAwakeMode(stored: "whileWorking"), .whileWorking),
        expectEqual("keep awake mode: each mode round trips through its stored text",
                    KeepAwakeMode.allCases.map { KeepAwakeMode(stored: $0.storageValue) },
                    KeepAwakeMode.allCases),
        expectEqual("keep awake mode: the three stored values differ",
                    Set(KeepAwakeMode.allCases.map(\.storageValue)).count, 3),
    ]
}

func keepAwakeScopeChecks() -> [Outcome] {
    [
        expectEqual("keep awake scope: default is Mac only", KeepAwakeScope.default, .macOnly),
        expectEqual("keep awake scope: nothing stored gives the default", KeepAwakeScope(stored: nil), .macOnly),
        expectEqual("keep awake scope: an unknown stored value gives the default",
                    KeepAwakeScope(stored: "lidOpen"), .macOnly),
        expectEqual("keep awake scope: an empty stored value gives the default",
                    KeepAwakeScope(stored: ""), .macOnly),
        expectEqual("keep awake scope: Mac and display is read from its stored text",
                    KeepAwakeScope(stored: "macAndDisplay"), .macAndDisplay),
        expectEqual("keep awake scope: Mac only is read from its stored text",
                    KeepAwakeScope(stored: "macOnly"), .macOnly),
        expectEqual("keep awake scope: each scope round trips through its stored text",
                    KeepAwakeScope.allCases.map { KeepAwakeScope(stored: $0.storageValue) },
                    KeepAwakeScope.allCases),
        expectEqual("keep awake scope: the two stored values differ",
                    Set(KeepAwakeScope.allCases.map(\.storageValue)).count, 2),
    ]
}

func keepAwakeWorkingCountChecks() throws -> [Outcome] {
    try withSandbox { root in
        let executable = root.appendingPathComponent("claude")
        try write(executable, "#!/bin/sh\nexit 0\n")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable.path)
        func count(_ output: String, status: Int32 = 0) -> Int? {
            let runner = BkfRecorder { _ in ProcessResult(status: status, stdout: output, stderr: "") }
            return try? ClaudeSessionStatuses(
                locate: { executable }, runner: runner, path: { "/usr/bin" }, environment: { [:] }
            ).busyCount()
        }
        let quiet = #"{"kind":"interactive","status":"idle"}, {"kind":"interactive","status":"waiting"}, {"kind":"background","state":"done"}"#
        let busy = #"{"kind":"interactive","status":"busy"}, {"kind":"background","status":"busy"}"#
        return [
            expectEqual("keep awake count: no sessions is zero", count("[]"), 0),
            expectEqual("keep awake count: idle, waiting and finished sessions do not count", count("[\(quiet)]"), 0),
            expectEqual("keep awake count: each busy session counts once, of any kind", count("[\(quiet), \(busy)]"), 2),
            expectEqual("keep awake count: a failed command gives no count", count("[\(busy)]", status: 1), nil),
            expectEqual("keep awake count: an unreadable answer gives no count", count("{}"), nil),
        ]
    }
}
