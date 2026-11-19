import Foundation

/// The text the agent reads for one task. Pure: it builds the text and writes nothing.
public enum TaskPrompt {
    /// English text with the title on the first line (never `#`, which Claude Code reads as a memory shortcut), the body (when not empty), the source (when set), where
    /// to work, who reviews, and the two signals. The CLI path is single-quoted for the shell.
    public static func text(task: TaskCard, options: TaskLaunchOptions, worktree: TaskWorktree.Prepared?, cliPath: String) -> String {
        let cli = ShellQuote.quote(cliPath)
        var sections = ["Task: \(task.title)"]
        let body = task.body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !body.isEmpty {
            sections.append(body)
        }
        if let source = task.source, !source.isEmpty {
            sections.append("Source: \(source)")
        }
        sections.append(whereToWork(worktree))
        sections.append(review(options.reviewer))
        sections.append(signals(cli: cli))
        return sections.joined(separator: "\n\n") + "\n"
    }

    // MARK: - Private

    private static func whereToWork(_ worktree: TaskWorktree.Prepared?) -> String {
        guard let worktree else {
            return "Where to work: the repository folder, with no worktree, because it is not a git repository. Work in that folder."
        }
        return "Where to work: the git worktree at \(worktree.path), on the branch \(worktree.branch). "
            + "Do all the work in that worktree and on that branch, and keep it there."
    }

    private static func review(_ reviewer: String) -> String {
        reviewer.isEmpty
            ? "Review: no separate review was requested."
            : "Reviewer: \(reviewer)."
    }

    private static func signals(cli: String) -> String {
        [
            "The task id is already in the environment, so the commands below take no id.",
            "When the work is done, reviewed and committed on the branch, run `\(cli) ready --note \"<one-line summary>\"` "
                + "so the card moves to \"To be merged\", then wait for the owner.",
            "After the owner asks for the merge and the branch is merged into the default branch, run `\(cli) done`.",
        ].joined(separator: "\n\n")
    }
}

/// The command line typed into a tmux window to start the agent on a prompt file. Pure.
public enum TaskCommandLine {
    public static func build(options: TaskLaunchOptions, promptFile: String) -> String {
        let prompt = "\"$(cat \(ShellQuote.quote(promptFile)))\""
        switch options.implementer {
        case .claude:
            return "claude --model \(ShellQuote.quote(options.model)) --effort \(ShellQuote.quote(options.effort)) \(prompt)"
        case .codex:
            let effort = ShellQuote.quote("model_reasoning_effort=\"\(options.effort)\"")
            return "codex -m \(ShellQuote.quote(options.model)) -c \(effort) \(prompt)"
        }
    }
}
