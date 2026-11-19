import Foundation

/// What one `agentic-task` run prints and returns. Each stream is empty or ends with a line break.
public struct TaskCLIResult: Equatable, Sendable {
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String

    public init(exitCode: Int32, stdout: String, stderr: String) {
        self.exitCode = exitCode
        self.stdout = stdout
        self.stderr = stderr
    }
}

/// The command an agent runs from its worktree to report progress: `ready`, `done` and `show`.
/// The task id comes from `AGENTIC_TASK`, the folder from `AGENTIC_TASKS_DIR`. Logic only: the
/// executable in `Sources/AgenticTaskCLI` passes in the process, the environment and the folder.
public enum TaskCLI {
    public static let usage = """
        Usage: agentic-task <command>

        Run this from the tmux window the Agentic board opened for the task.

          ready [--note <text>]  The work is committed on the branch: the task moves to "To be merged".
                                 Refused while the worktree has uncommitted changes.
          done                   The owner merged the branch: the task moves to "Done".
          show                   Print the task's title, status, branch and worktree.
          help                   Print this text.

        Environment: AGENTIC_TASK (the task id, set by Agentic) and AGENTIC_TASKS_DIR (the task folder,
        optional; the default is the one the app uses).
        """

    /// Runs one command. Every failure is one line on stderr starting `agentic-task: ` and leaves
    /// the task file unchanged. Git is read-only: `status`, `rev-parse`, never a change.
    public static func run(
        arguments: [String], environment: [String: String], currentDirectory: String,
        runner: any ProcessRunning, git: URL, now: Date
    ) -> TaskCLIResult {
        guard let first = arguments.first else {
            return TaskCLIResult(exitCode: 2, stdout: usage + "\n", stderr: "")
        }
        if ["help", "--help", "-h"].contains(first) {
            return TaskCLIResult(exitCode: 0, stdout: usage + "\n", stderr: "")
        }
        let directory = tasksDirectory(environment)
        do {
            let command = try parse(arguments)
            let id = try taskID(environment)
            let context = Context(store: TaskStore(directory: directory), id: id, currentDirectory: currentDirectory,
                                  runner: runner, git: git, now: now)
            return TaskCLIResult(exitCode: 0, stdout: try execute(command, context) + "\n", stderr: "")
        } catch let failure as CLIFailure {
            return failed(failure.exitCode, failure.message)
        } catch let error as TaskError {
            let refusal = failure(for: error, directory: directory)
            return failed(refusal.exitCode, refusal.message)
        } catch {
            return failed(1, "the command failed: \(oneLine("\(error)"))")
        }
    }

    // MARK: - Private types

    private enum Command: Equatable {
        case ready(note: String?)
        case done
        case show
    }

    /// The inputs of one command, gathered before the command runs.
    private struct Context {
        let store: TaskStore
        let id: String
        let currentDirectory: String
        let runner: any ProcessRunning
        let git: URL
        let now: Date
    }

    /// A refusal: the exit status and the message after `agentic-task: `.
    private struct CLIFailure: Error {
        let exitCode: Int32
        let message: String
    }

    // MARK: - Parsing and the environment

    private static func parse(_ arguments: [String]) throws -> Command {
        let rest = Array(arguments.dropFirst())
        switch arguments[0] {
        case "ready":
            if rest.isEmpty {
                return .ready(note: nil)
            }
            guard rest[0] == "--note" else {
                throw unexpected(rest[0])
            }
            guard rest.count == 2 else {
                if rest.count == 1 {
                    throw CLIFailure(exitCode: 2, message: "--note needs the text of the note, for example: agentic-task ready --note \"<one-line summary>\"")
                }
                throw unexpected(rest[2])
            }
            return .ready(note: rest[1])
        case "done", "show":
            if let extra = rest.first {
                throw unexpected(extra)
            }
            return arguments[0] == "done" ? .done : .show
        default:
            throw CLIFailure(exitCode: 2, message: "unknown command \"\(oneLine(arguments[0]))\"; run `agentic-task help` for the commands")
        }
    }

    private static func unexpected(_ argument: String) -> CLIFailure {
        CLIFailure(exitCode: 2, message: "unexpected argument \"\(oneLine(argument))\"; run `agentic-task help` for the commands")
    }

    private static func taskID(_ environment: [String: String]) throws -> String {
        guard let id = environment["AGENTIC_TASK"], !id.isEmpty else {
            throw CLIFailure(exitCode: 1, message: "AGENTIC_TASK is not set; run this from the tmux window the Agentic board opened for the task.")
        }
        guard TaskID.isValid(id) else {
            throw CLIFailure(exitCode: 1, message: "AGENTIC_TASK is not a valid task id; run this from the tmux window the Agentic board opened for the task.")
        }
        return id
    }

    private static func tasksDirectory(_ environment: [String: String]) -> URL {
        if let folder = environment["AGENTIC_TASKS_DIR"], !folder.isEmpty {
            return URL(fileURLWithPath: folder, isDirectory: true)
        }
        return TaskStore.defaultDirectory
    }

    // MARK: - Commands

    private static func execute(_ command: Command, _ context: Context) throws -> String {
        let store = context.store
        let id = context.id
        let card = try store.read(id: id)
        switch command {
        case .show:
            return showText(card)
        case .done:
            try requireTransition(card, command: "done") { try $0.markDone() }
            let saved = try store.update(id: id, now: context.now) { try $0.markDone() }
            return "Task \"\(saved.title)\" is now Done."
        case .ready(let note):
            try requireTransition(card, command: "ready") { try $0.markReady(branch: nil, head: nil, note: note) }
            let state = try worktreeState(context)
            let saved = try store.update(id: id, now: context.now) {
                try $0.markReady(branch: state.branch, head: state.head, note: note)
            }
            return readyText(saved.title, branch: state.branch, head: state.head)
        }
    }

    /// Refuses a transition the status does not allow, before any git call or write.
    private static func requireTransition(_ card: TaskCard, command: String, _ change: (inout TaskCard) throws -> Void) throws {
        var probe = card
        do {
            try change(&probe)
        } catch TaskError.invalidTransition(let from, _) {
            throw CLIFailure(exitCode: 1, message: "cannot run `\(command)` while the task is \(from.rawValue); it must be working or review.")
        }
    }

    private static func showText(_ card: TaskCard) -> String {
        [
            "title: \(card.title)",
            "status: \(card.status.rawValue)",
            "branch: \(card.branch ?? "-")",
            "worktree: \(card.worktree ?? "-")",
        ].joined(separator: "\n")
    }

    private static func readyText(_ title: String, branch: String?, head: String?) -> String {
        var details = [String]()
        if let branch {
            details.append("branch \(branch)")
        }
        if let head {
            details.append(String(head.prefix(7)))
        }
        let suffix = details.isEmpty ? "" : " (\(details.joined(separator: ", ")))"
        return "Task \"\(title)\" is now To be merged\(suffix)."
    }

    // MARK: - Git

    private struct WorktreeState {
        let branch: String?
        let head: String?
    }

    /// Nil branch and head outside a git work tree. Inside one, a dirty tree is refused.
    private static func worktreeState(_ context: Context) throws -> WorktreeState {
        let git = Git(runner: context.runner, git: context.git, directory: context.currentDirectory)
        guard try git.result(["rev-parse", "--is-inside-work-tree"]).status == 0 else {
            return WorktreeState(branch: nil, head: nil)
        }
        guard try git.text(["status", "--porcelain"]).isEmpty else {
            throw CLIFailure(exitCode: 1, message: "the worktree has uncommitted changes; commit them on the branch, then run `agentic-task ready` again.")
        }
        return WorktreeState(
            branch: try git.text(["rev-parse", "--abbrev-ref", "HEAD"]),
            head: try git.text(["rev-parse", "HEAD"])
        )
    }

    /// Read-only git calls, each an argument array sent through the runner, never a shell.
    private struct Git {
        let runner: any ProcessRunning
        let git: URL
        let directory: String

        /// The raw result of `git -C <directory> <arguments>`. Throws only when git cannot be started.
        func result(_ arguments: [String]) throws -> ProcessResult {
            do {
                return try runner.run(git, arguments: ["-C", directory] + arguments, environment: TaskWorktree.gitEnvironment())
            } catch {
                throw CLIFailure(exitCode: 1, message: "git could not be run: \(oneLine("\(error)"))")
            }
        }

        /// The trimmed output of a call that must succeed.
        func text(_ arguments: [String]) throws -> String {
            let outcome = try result(arguments)
            guard outcome.status == 0 else {
                let reason = oneLine(outcome.stderr).isEmpty ? "exit status \(outcome.status)" : oneLine(outcome.stderr)
                throw CLIFailure(exitCode: 1, message: "git \(arguments.joined(separator: " ")) failed: \(reason)")
            }
            return outcome.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    // MARK: - Messages

    private static func failure(for error: TaskError, directory: URL) -> CLIFailure {
        let fix = "run this from the tmux window the Agentic board opened for the task."
        switch error {
        case .invalidID:
            return CLIFailure(exitCode: 1, message: "AGENTIC_TASK is not a valid task id; \(fix)")
        case .unknownTask(let id):
            return CLIFailure(exitCode: 1, message: "no task \(id) is in \(directory.path); the task may have been deleted, and \(fix)")
        case .corruptFile(let name):
            return CLIFailure(exitCode: 1, message: "the task file \(name) cannot be read as a task and was left unchanged; fix or restore it, then run the command again.")
        case .invalidTransition(let from, _):
            return CLIFailure(exitCode: 1, message: "the task is \(from.rawValue), so this command cannot run.")
        default:
            return CLIFailure(exitCode: 1, message: "the task could not be saved (\(oneLine("\(error)"))); the task file was left as it was.")
        }
    }

    private static func failed(_ exitCode: Int32, _ message: String) -> TaskCLIResult {
        TaskCLIResult(exitCode: exitCode, stdout: "", stderr: "agentic-task: \(message)\n")
    }

    /// Text as one line: line breaks become spaces, so a message from outside stays one line.
    private static func oneLine(_ text: String) -> String {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
