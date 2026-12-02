import Foundation
import AgenticCore

func bkfLaunchChecks() throws -> [Outcome] {
    let titleRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
    _ = try bkfTestClient(titleRecorder).launch(BkfLaunchRequest(
        agent: .claude, dir: "/Volumes/Sample/repo", title: "Sample title", newWorktree: true
    ))
    let plainRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
    _ = try bkfTestClient(plainRecorder).launch(BkfLaunchRequest(agent: .codex, dir: "/Volumes/Sample/repo"))
    let remoteRecorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
    _ = try bkfTestClient(remoteRecorder).launch(BkfLaunchRequest(
        agent: .claude, dir: "/Volumes/Sample/repo", remoteControl: true
    ))
    let claude = try RoleChoice(agent: .claude, model: "opus", effort: "high")
    let codex = try RoleChoice(agent: .codex, model: "gpt-6-luna", effort: "high")
    func options(_ session: RoleChoice, _ remote: Bool) -> TaskLaunchOptions {
        TaskLaunchOptions(mode: .free, sessionRole: .implementer, session: session, other: nil, remoteControl: remote)
    }
    let titleArguments = titleRecorder.calls.first?.arguments ?? []
    let plainArguments = plainRecorder.calls.first?.arguments ?? []
    return [
        expectEqual("bkf launch title: a title and a new worktree are passed as --title T --worktree new",
                    titleArguments, [
                        "launch", "claude", "--dir", "/Volumes/Sample/repo", "--title", "Sample title",
                        "--worktree", "new", "--no-attach", "--json",
                    ]),
        expect("bkf launch title: no title and no new worktree pass neither flag",
               !plainArguments.contains("--title") && !plainArguments.contains("--worktree")),
        expect("bkf launch contract: no launch ever sends --task, --no-task or --reviewer",
               ![titleArguments, plainArguments, remoteRecorder.calls.first?.arguments ?? []].contains { arguments in
                   arguments.contains("--task") || arguments.contains("--no-task") || arguments.contains("--reviewer")
               }),
        expect("bkf launch remote control: --remote-control is passed only when asked",
               (remoteRecorder.calls.first?.arguments ?? []).contains("--remote-control")
                && !plainArguments.contains("--remote-control")),
        expect("task launch options: remote control reaches a Claude session only",
               options(claude, true).launchesWithRemoteControl && !options(codex, true).launchesWithRemoteControl
                && !options(claude, false).launchesWithRemoteControl),
    ]
}
