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
    return [
        expectEqual("bkf launch reviewer: a reviewer is passed as --reviewer after --no-task",
                    withRecorder.calls.first?.arguments, [
                        "launch", "claude", "--dir", "/Volumes/Sample/repo", "--no-task",
                        "--reviewer", "Ana", "--no-attach", "--json",
                    ]),
        expect("bkf launch reviewer: no reviewer passes no --reviewer",
               !(plainRecorder.calls.first?.arguments ?? []).contains("--reviewer")),
    ]
}
