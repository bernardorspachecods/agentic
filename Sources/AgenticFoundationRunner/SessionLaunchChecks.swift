import Foundation
import AgenticCore

/// `SessionLaunch`: the standard session is Claude with no model and no effort; a model and an effort pass
/// only in the safe shape; the request carries the folder and the size and no task or prompt.
func sessionLaunchChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let standard = SessionLaunch.standard
    outcomes.append(expectEqual("session launch: standard opens Claude", standard.agent, .claude))
    outcomes.append(expectEqual("session launch: standard has no model", standard.model, nil))
    outcomes.append(expectEqual("session launch: standard has no effort", standard.effort, nil))

    let folder = "/Volumes/Sample/repo"
    let size = TerminalSize.clamped(columns: 100, rows: 30)
    let standardRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    _ = try? bkfTestClient(standardRecorder).launch(standard.request(folder: folder, size: size))
    outcomes.append(expectEqual("session launch: standard runs bkf launch claude with no task, model or effort",
                                standardRecorder.calls.first?.arguments, [
                                    "launch", "claude", "--dir", folder, "--no-task",
                                    "--size", "100x30", "--no-attach", "--json",
                                ]))
    outcomes.append(expectEqual("session launch: standard request is Claude with no task or prompt",
                                standard.request(folder: folder, size: nil),
                                BkfLaunchRequest(agent: .claude, dir: folder)))

    let codexRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    let codex = try? SessionLaunch(agent: .codex, model: "gpt-6-luna", effort: "high")
    _ = try? bkfTestClient(codexRecorder).launch((codex ?? .standard).request(folder: folder, size: nil))
    outcomes.append(expectEqual("session launch: a Codex session with a model and an effort passes both to bkf",
                                codexRecorder.calls.first?.arguments, [
                                    "launch", "codex", "--dir", folder, "--no-task",
                                    "--model", "gpt-6-luna", "--effort", "high", "--no-attach", "--json",
                                ]))
    outcomes.append(expectEqual("session launch: the agent of a Codex session is codex",
                                (codex ?? .standard).request(folder: folder, size: nil).agent, .codex))

    outcomes.append(expect("session launch: a model and an effort in the safe shape are accepted",
                           (try? SessionLaunch(agent: .claude, model: "opus", effort: "max")) != nil
                            && (try? SessionLaunch(agent: .claude, model: "claude_3.5-sonnet")) != nil
                            && (try? SessionLaunch(agent: .codex, effort: "low.1")) != nil))
    for model in ["a b", "a;b", "$(id)", ""] {
        outcomes.append(expectError("session launch: unsafe model refused: \(model.debugDescription)",
                                    TaskLaunchError.invalidModel(model)) {
            try SessionLaunch(agent: .claude, model: model)
        })
    }
    for effort in ["hi gh", "hi'gh", String(repeating: "e", count: 41)] {
        outcomes.append(expectError("session launch: unsafe effort refused: \(effort.debugDescription)",
                                    TaskLaunchError.invalidEffort(effort)) {
            try SessionLaunch(agent: .claude, effort: effort)
        })
    }
    outcomes.append(expectEqual("session launch: the agent mapping is claude to claude",
                                BkfAgent.agent(for: .claude), .claude))
    outcomes.append(expectEqual("session launch: the agent mapping is codex to codex",
                                BkfAgent.agent(for: .codex), .codex))
    return outcomes
}
