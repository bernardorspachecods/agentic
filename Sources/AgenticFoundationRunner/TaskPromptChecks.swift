import Foundation
import AgenticCore

/// `TaskPrompt.text`: each required part is present, and the CLI path is quoted for the shell.
func taskPromptChecks() -> [Outcome] {
    let options = try! TaskLaunchOptions(implementer: .claude, model: "opus", effort: "high", reviewer: "Ana")
    let cli = "/Users/Ana's Tools/agentic"
    let quotedCLI = "'/Users/Ana'\\''s Tools/agentic'"
    var task = worktreeTask()
    task.body = "First line.\n\nSecond line."
    task.source = "backlog:plans/backlog.md#Login"
    let worktree = TaskWorktree.Prepared(path: "/Users/x/repo/.claude/worktrees/task-fix-login-3f2a", branch: "task/fix-login-3f2a")
    let text = TaskPrompt.text(task: task, options: options, worktree: worktree, cliPath: cli)
    var outcomes = [Outcome]()

    outcomes.append(expect("task prompt: the title is the first line", text.hasPrefix("Task: Fix login\n\n")))
    outcomes.append(expect("task prompt: the first character is not #", text.first != "#"))
    outcomes.append(expect("task prompt: no line starts with #", !text.split(separator: "\n").contains { $0.hasPrefix("#") }))
    outcomes.append(expect("task prompt: the body is included", text.contains("First line.\n\nSecond line.")))
    outcomes.append(expect("task prompt: the source is included", text.contains("Source: backlog:plans/backlog.md#Login")))
    outcomes.append(expect("task prompt: the worktree path is included", text.contains(worktree.path)))
    outcomes.append(expect("task prompt: the branch is included", text.contains("task/fix-login-3f2a")))
    outcomes.append(expect("task prompt: the work stays in that worktree and branch",
                           text.contains("keep it there")))
    outcomes.append(expect("task prompt: the reviewer is included", text.contains("Reviewer: Ana.")))
    outcomes.append(expect("task prompt: the ready signal runs the quoted CLI",
                           text.contains("run `\(quotedCLI) ready --note \"<one-line summary>\"`")))
    outcomes.append(expect("task prompt: the ready signal moves the card to To be merged",
                           text.contains("\"To be merged\", then wait for the owner.")))
    outcomes.append(expect("task prompt: the done signal runs the quoted CLI",
                           text.contains("run `\(quotedCLI) done`")))
    outcomes.append(expect("task prompt: the task id is already in the environment",
                           text.contains("already in the environment, so the commands below take no id")))
    outcomes.append(expect("task prompt: ends with one newline", text.hasSuffix("done`.\n")))

    let bare = TaskPrompt.text(
        task: worktreeTask(), options: try! TaskLaunchOptions(implementer: .codex, model: "gpt-5", effort: "low", reviewer: ""),
        worktree: nil, cliPath: "/bin/agentic"
    )
    outcomes.append(expect("task prompt: no worktree names the repository folder",
                           bare.contains("the repository folder, with no worktree")))
    outcomes.append(expect("task prompt: no reviewer says no separate review was requested",
                           bare.contains("no separate review was requested.")))
    outcomes.append(expect("task prompt: no source and no body add no line for them",
                           !bare.contains("Source:") && bare.hasPrefix("Task: Fix login\n\nWhere to work:")))
    outcomes.append(expect("task prompt: a plain CLI path is quoted too", bare.contains("run `'/bin/agentic' done`")))
    return outcomes
}

/// `TaskCommandLine.build`: the exact text for each agent, with a prompt path that has a space and one that has a quote.
func taskCommandLineChecks() -> [Outcome] {
    let claude = try! TaskLaunchOptions(implementer: .claude, model: "opus", effort: "high", reviewer: "")
    let codex = try! TaskLaunchOptions(implementer: .codex, model: "gpt-5.1", effort: "high", reviewer: "")
    return [
        expectEqual("task command line: claude with a plain path",
                    TaskCommandLine.build(options: claude, promptFile: "/tmp/p.md"),
                    "claude --model 'opus' --effort 'high' \"$(cat '/tmp/p.md')\""),
        expectEqual("task command line: claude with a space in the path (Application Support)",
                    TaskCommandLine.build(options: claude, promptFile: "/Users/x/Library/Application Support/Agentic/p.md"),
                    "claude --model 'opus' --effort 'high' \"$(cat '/Users/x/Library/Application Support/Agentic/p.md')\""),
        expectEqual("task command line: claude with a quote in the path",
                    TaskCommandLine.build(options: claude, promptFile: "/tmp/it's/p.md"),
                    "claude --model 'opus' --effort 'high' \"$(cat '/tmp/it'\\''s/p.md')\""),
        expectEqual("task command line: codex with a plain path",
                    TaskCommandLine.build(options: codex, promptFile: "/tmp/p.md"),
                    "codex -m 'gpt-5.1' -c 'model_reasoning_effort=\"high\"' \"$(cat '/tmp/p.md')\""),
        expectEqual("task command line: codex with a space in the path",
                    TaskCommandLine.build(options: codex, promptFile: "/Users/x/Library/Application Support/Agentic/p.md"),
                    "codex -m 'gpt-5.1' -c 'model_reasoning_effort=\"high\"' \"$(cat '/Users/x/Library/Application Support/Agentic/p.md')\""),
        expectEqual("task command line: codex with a quote in the path",
                    TaskCommandLine.build(options: codex, promptFile: "/tmp/it's/p.md"),
                    "codex -m 'gpt-5.1' -c 'model_reasoning_effort=\"high\"' \"$(cat '/tmp/it'\\''s/p.md')\""),
    ]
}
