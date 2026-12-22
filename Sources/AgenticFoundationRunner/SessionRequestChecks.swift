import Foundation
import AgenticCore

func sessionRequestChecks() throws -> [Outcome] {
    try withSandbox { base in
        let repo = base.appendingPathComponent("repo", isDirectory: true)
        let inside = repo.appendingPathComponent("sub", isDirectory: true)
        let plain = base.appendingPathComponent("plain", isDirectory: true)
        for folder in [repo.appendingPathComponent(".git"), inside, plain] {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        let claude = TaskLaunchOptions(
            mode: .implement, session: try RoleChoice(agent: .claude, model: "sonnet", effort: "high"), remoteControl: true
        )
        let codex = TaskLaunchOptions(
            mode: .free, session: try RoleChoice(agent: .codex, model: "gpt-6-luna", effort: "low"), remoteControl: true
        )
        func arguments(
            _ options: TaskLaunchOptions, _ folder: URL, title: String? = nil, promptFile: String? = nil
        ) throws -> [String]? {
            let recorder = BkfRecorder { _ in ProcessResult(status: 0, stdout: bkfSampleLaunch, stderr: "") }
            _ = try bkfTestClient(recorder).launch(
                options.request(folder: folder.path, title: title, promptFile: promptFile, size: nil)
            )
            return recorder.calls.first?.arguments
        }
        return [
            expectEqual("session request: without a description the mode adds no prompt",
                        claude.prompt(description: nil, images: []), nil),
            expectEqual("session request: with a description the mode applies",
                        claude.prompt(description: "Fix it", images: []), "w: Fix it\n"),
            expectEqual("session request: without a description it still has a worktree, model, effort and remote control",
                        try arguments(claude, repo), [
                            "launch", "claude", "--dir", repo.path, "--worktree", "new", "--model", "sonnet",
                            "--effort", "high", "--remote-control", "--no-attach", "--json",
                        ]),
            expectEqual("session request: a description adds only the title and the prompt",
                        try arguments(claude, repo, title: "Fix it", promptFile: "/p.md"), [
                            "launch", "claude", "--dir", repo.path, "--title", "Fix it", "--worktree", "new",
                            "--prompt-file", "/p.md", "--model", "sonnet", "--effort", "high", "--remote-control",
                            "--no-attach", "--json",
                        ]),
            expect("session request: a folder inside a repository has a new worktree",
                   try arguments(claude, inside)?.contains("--worktree") == true),
            expect("session request: a folder outside git has no worktree",
                   try arguments(claude, plain)?.contains("--worktree") == false),
            expect("session request: Codex gets no remote control",
                   try arguments(codex, repo)?.prefix(2) == ["launch", "codex"]
                       && arguments(codex, repo)?.contains("--remote-control") == false),
        ]
    }
}
