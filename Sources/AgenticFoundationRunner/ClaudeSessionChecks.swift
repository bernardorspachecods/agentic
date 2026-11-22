import Foundation
import AgenticCore

func claudeSessionChecks() throws -> [Outcome] {
    let working = "11111111-1111-4111-8111-111111111111"
    let waiting = "22222222-2222-4222-8222-222222222222"
    let idle = "33333333-3333-4333-8333-333333333333"
    let cliChecks = try withSandbox { root in
        let executable = root.appendingPathComponent("claude")
        try write(executable, "#!/bin/sh\nexit 0\n")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable.path)
        let secondBin = root.appendingPathComponent("second", isDirectory: true)
        try FileManager.default.createDirectory(at: secondBin, withIntermediateDirectories: true)
        let second = secondBin.appendingPathComponent("claude")
        try write(second, "#!/bin/sh\nexit 0\n")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: second.path)
        let output = #"[17, {"kind":"interactive","sessionId":"\#(working)","status":"busy"}, {"kind":"interactive","sessionId":"\#(waiting)","status":"waiting"}, {"kind":"interactive","sessionId":"\#(idle)","status":"idle"}, {"kind":"background","sessionId":"44444444-4444-4444-8444-444444444444","status":"waiting"}, {"kind":"interactive","sessionId":"55555555-5555-4555-8555-555555555555","status":"new-state"}]"#
        let runner = BkfRecorder { _ in ProcessResult(status: 0, stdout: output, stderr: "") }
        let reader = ClaudeSessionStatuses(
            locate: { executable }, runner: runner, timeout: 3,
            path: { "/login/bin:/usr/bin" }, environment: { ["TMUX": "secret", "TMUX_PANE": "%2", "KEEP": "yes"] }
        )
        let values = try reader.fetch()
        let call = runner.calls.first
        return [
            expectEqual("claude status arguments", call?.arguments ?? [], ClaudeSessionStatuses.arguments),
            expectEqual("claude status timeout", call?.timeout, 3),
            expectEqual("claude status environment", call?.environment ?? [:], ["PATH": "/login/bin:/usr/bin", "KEEP": "yes"]),
            expectEqual("claude status parse", values, [working: .busy, waiting: .waiting, idle: .idle]),
            expectEqual("claude executable search", ClaudeSessionStatuses.findExecutable(
                path: "\(root.path):\(secondBin.path)"
            ), executable),
            expectEqual("claude duplicate UUID ignored", try ClaudeSessionStatuses.parse(Data(#"[{"kind":"interactive","sessionId":"\#(working)","status":"busy"},{"kind":"interactive","sessionId":"\#(working.uppercased())","status":"waiting"}]"#.utf8)), [:]),
            expectError("claude malformed root", ClaudeSessionStatusError.unrecognizedFormat) {
                try ClaudeSessionStatuses.parse(Data("{}".utf8))
            },
        ]
    }

    let active = try claudeTask(id: "live", uuid: waiting, attention: #"{"reason":"prompt","since":"2026-11-21T10:00:00Z","note":"waiting for your reply"}"#)
    let busy = try claudeTask(id: "busy", uuid: working, attention: #"{"reason":"prompt","since":"2026-11-21T10:00:00Z","note":"waiting for your approval"}"#)
    let manual = try claudeTask(id: "manual", uuid: idle, attention: #"{"reason":"quota","since":"2026-11-21T10:00:00Z","note":"renew plan"}"#)
    let failed = try claudeTask(id: "failed", uuid: idle, status: "failed", attention: #"{"reason":"prompt","since":"2026-11-21T10:00:00Z","note":"waiting for your reply"}"#)
    let stopped = try claudeTask(id: "stopped", uuid: idle, attention: #"{"reason":"prompt","since":"2026-11-21T10:00:00Z","note":"stopped on an error"}"#)
    let waitStates = ClaudeBoardOverlay.statesByTaskID([active], statuses: [waiting: .waiting])
    let busyStates = ClaudeBoardOverlay.statesByTaskID([busy], statuses: [working: .busy])
    let idleStates = ClaudeBoardOverlay.statesByTaskID([manual], statuses: [idle: .waiting])
    let failedStates = ClaudeBoardOverlay.statesByTaskID([failed], statuses: [idle: .waiting])
    let waitResult = ClaudeBoardOverlay.apply([active], statesByTaskID: waitStates)[0]
    let busyResult = ClaudeBoardOverlay.apply([busy], statesByTaskID: busyStates)[0]
    let missingResult = ClaudeBoardOverlay.apply([active], statesByTaskID: [:])[0]
    let manualResult = ClaudeBoardOverlay.apply([manual], statesByTaskID: idleStates)[0]
    let failedResult = ClaudeBoardOverlay.apply([failed], statesByTaskID: failedStates)[0]
    let stoppedResult = ClaudeBoardOverlay.apply([stopped], statesByTaskID: idleStates)[0]
    let duplicateTasks = [active, active.showing(attention: active.attention)]
    let duplicateStates = ClaudeBoardOverlay.statesByTaskID(duplicateTasks, statuses: [waiting: .waiting])
    let duplicate = ClaudeBoardOverlay.apply(duplicateTasks, statesByTaskID: duplicateStates)
    return cliChecks + [
        expectEqual("claude wait overlay", waitResult.attention?.note, ClaudeBoardOverlay.waitingNote),
        expectEqual("claude busy clears hook mark", busyResult.attention, nil),
        expectEqual("claude missing row clears hook mark", missingResult.attention, nil),
        expectEqual("claude unrelated attention preserved", manualResult.attention, manual.attention),
        expectEqual("claude failed task preserved", failedResult.status, .failed),
        expectEqual("claude error attention preserved", stoppedResult.attention, stopped.attention),
        expectEqual("claude duplicate card UUID ignored", duplicate.map(\.attention), [nil, nil]),
        expect("claude idle detail does not complete task", ClaudeBoardOverlay.isIdle(
            try claudeTask(id: "idle", uuid: idle), statesByTaskID: ["idle": .idle]
        )),
    ]
}

private func claudeTask(id: String, uuid: String, status: String = "working", attention: String = "null") throws -> BkfTask {
    let session = #"{"agent":"claude","claude_session_id":"\#(uuid)"}"#
    let listing = try BkfTaskListing.decode(Data(bkfListingJSON(tasks: [
        bkfTaskJSON(id: id, kind: "task", status: status, parent: "null", source: "null", attention: attention,
                    session: session, worktree: "null", exit: "null"),
    ]).utf8))
    return listing.tasks[0]
}
