import Foundation
import AgenticCore

/// `bkf launch` gets `--reviewer` only when a reviewer is set; the app starts sessions with it.
func bkfLaunchReviewerChecks() throws -> [Outcome] {
    let withRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    _ = try bkfTestClient(withRecorder).launch(BkfLaunchRequest(
        agent: .claude, dir: "/Volumes/Sample/repo", reviewer: "Ana"
    ))
    let plainRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    _ = try bkfTestClient(plainRecorder).launch(BkfLaunchRequest(agent: .codex, dir: "/Volumes/Sample/repo", task: "t-1"))
    let remoteRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunchNoTask, stderr: "") }
    _ = try bkfTestClient(remoteRecorder).launch(BkfLaunchRequest(
        agent: .claude, dir: "/Volumes/Sample/repo", remoteControl: true
    ))
    let claude = try RoleChoice(agent: .claude, model: "opus", effort: "high")
    let codex = try RoleChoice(agent: .codex, model: "gpt-6-luna", effort: "high")
    func options(_ session: RoleChoice, _ remote: Bool) -> TaskLaunchOptions {
        TaskLaunchOptions(mode: .free, sessionRole: .implementer, session: session, other: nil, remoteControl: remote)
    }
    return [
        expect("bkf launch remote control: --remote-control is passed only when asked",
               (remoteRecorder.calls.first?.arguments ?? []).contains("--remote-control")
                && !(plainRecorder.calls.first?.arguments ?? []).contains("--remote-control")),
        expect("task launch options: remote control reaches a Claude session only",
               options(claude, true).launchesWithRemoteControl && !options(codex, true).launchesWithRemoteControl
                && !options(claude, false).launchesWithRemoteControl),
        expectEqual("bkf launch reviewer: a reviewer is passed as --reviewer after --no-task",
                    withRecorder.calls.first?.arguments, [
                        "launch", "claude", "--dir", "/Volumes/Sample/repo", "--no-task",
                        "--reviewer", "Ana", "--no-attach", "--json",
                    ]),
        expect("bkf launch reviewer: no reviewer passes no --reviewer",
               !(plainRecorder.calls.first?.arguments ?? []).contains("--reviewer")),
    ]
}
