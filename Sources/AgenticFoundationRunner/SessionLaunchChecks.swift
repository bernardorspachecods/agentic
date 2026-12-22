import Foundation
import AgenticCore

func sessionLaunchChecks() throws -> [Outcome] {
    let folder = "/Volumes/Sample/repo"
    let recorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
    let request = try SessionLaunch(model: "sonnet").request(folder: folder, size: TerminalSize.clamped(columns: 100, rows: 30))
    _ = try bkfTestClient(recorder).launch(request)
    var outcomes = [
        expectEqual("session launch: Open Claude asks bkf for its own worktree and the chosen model, with no title or prompt",
                    recorder.calls.first?.arguments, [
                        "launch", "claude", "--dir", folder, "--worktree", "auto", "--model", "sonnet",
                        "--size", "100x30", "--no-attach", "--json",
                    ]),
        expect("session launch: a model in the safe shape is accepted",
               (try? SessionLaunch(model: "claude_3.5-sonnet")) != nil),
        expectEqual("session launch: the agent mapping is claude to claude", BkfAgent.agent(for: .claude), .claude),
        expectEqual("session launch: the agent mapping is codex to codex", BkfAgent.agent(for: .codex), .codex),
    ]
    for model in ["a b", "a;b", "$(id)", ""] {
        outcomes.append(expectError("session launch: unsafe model refused: \(model.debugDescription)",
                                    TaskLaunchError.invalidModel(model)) {
            try SessionLaunch(model: model)
        })
    }
    return outcomes
}
