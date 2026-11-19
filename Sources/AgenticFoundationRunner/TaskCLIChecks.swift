import Foundation
import AgenticCore

private let gitURL = URL(fileURLWithPath: "/usr/bin/git")
private let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)
private let laterNow = Date(timeIntervalSince1970: 1_800_000_500)

/// The git answers of a work tree: inside or not, the porcelain status, the branch and the head.
/// `failing` names one argument that makes its call fail with a git message.
private func gitAnswers(inside: Bool = true, dirty: String = "", failing: String? = nil) -> @Sendable ([String]) -> ProcessResult {
    { arguments in
        if let failing, arguments.contains(failing) {
            return ProcessResult(status: 1, stdout: "", stderr: "fatal: broken\nsecond line")
        }
        if arguments.contains("--is-inside-work-tree") {
            return inside ? ProcessResult(status: 0, stdout: "true\n", stderr: "")
                : ProcessResult(status: 128, stdout: "", stderr: "fatal: not a git repository")
        }
        if arguments.contains("status") {
            return ProcessResult(status: 0, stdout: dirty, stderr: "")
        }
        if arguments.contains("--abbrev-ref") {
            return ProcessResult(status: 0, stdout: "task/fix\n", stderr: "")
        }
        return ProcessResult(status: 0, stdout: "a1b2c3d4e5f60718293a4b5c6d7e8f9012345678\n", stderr: "")
    }
}

/// A task folder in `base`, with one task advanced to `status` (`start` and `markReady` set the run details).
private func cliTask(in base: URL, status: TaskStatus) throws -> (store: TaskStore, id: String) {
    let store = TaskStore(directory: base.appendingPathComponent("tasks", isDirectory: true))
    let card = try store.create(repoID: "repo", title: "Fix login", now: fixedNow)
    if status != .todo {
        try store.update(id: card.id, now: fixedNow) { try $0.start(worktree: "/w/fix", branch: "task/fix") }
    }
    if status == .review {
        try store.update(id: card.id, now: fixedNow) { try $0.markReady(branch: "task/fix", head: "old", note: "first") }
    }
    if status == .done {
        try store.update(id: card.id, now: fixedNow) { try $0.markDone() }
    }
    return (store, card.id)
}

/// The environment the app puts in a task window, with the folder of the sandbox store.
private func cliEnvironment(id: String, store: TaskStore) -> [String: String] {
    ["AGENTIC_TASK": id, "AGENTIC_TASKS_DIR": store.directory.path]
}

private func runCLI(_ arguments: [String], environment: [String: String], directory: String = "/w/fix",
                    runner: RecordingRunner) -> TaskCLIResult {
    TaskCLI.run(arguments: arguments, environment: environment, currentDirectory: directory,
                runner: runner, git: gitURL, now: laterNow)
}

/// One line on stderr, and it starts with `agentic-task: `.
private func isOneErrorLine(_ result: TaskCLIResult) -> Bool {
    result.stderr.hasPrefix("agentic-task: ") && result.stderr.hasSuffix("\n")
        && !result.stderr.dropLast().contains("\n")
}

/// The `agentic-task` command against a sandbox store and a recording fake git: exit codes, the saved
/// card, the exact first words of each message, and that no refused command writes the file.

/// The `agentic-task` command against a sandbox store and a recording fake git: exit codes, the saved
/// card, the exact first words of each message, and that no refused command writes the file.
func taskCLIChecks() throws -> [Outcome] {
    try withSandbox { base in
        try taskCLIReadyChecks(base) + taskCLIRefusalChecks(base) + taskCLIIdentityChecks(base) + taskCLIUsageChecks(base)
    }
}


/// The ready command: from working and review, outside git, a dirty tree, a failing git call.
private func taskCLIReadyChecks(_ base: URL) throws -> [Outcome] {
    var outcomes = [Outcome]()

    // ready from working and from review: branch, head and note are saved; the run details stay.
    for status in [TaskStatus.working, .review] {
        let (store, id) = try cliTask(in: base, status: status)
        let runner = RecordingRunner(respond: gitAnswers())
        let result = runCLI(["ready", "--note", "Fixed login"], environment: cliEnvironment(id: id, store: store), runner: runner)
        let saved = try store.read(id: id)
        let label = "task cli: ready from \(status.rawValue)"
        outcomes.append(expectEqual("\(label) exits 0", result.exitCode, 0))
        outcomes.append(expectEqual("\(label) prints one line with the branch and short head",
                                    result.stdout,
                                    "Task \"Fix login\" is now To be merged (branch task/fix, a1b2c3d).\n"))
        outcomes.append(expectEqual("\(label) saves status, branch, head and note",
                                    [saved.status.rawValue, saved.branch ?? "nil", saved.head ?? "nil", saved.readyNote ?? "nil"],
                                    ["review", "task/fix", "a1b2c3d4e5f60718293a4b5c6d7e8f9012345678", "Fixed login"]))
        outcomes.append(expectEqual("\(label) keeps the run details", saved.worktree, "/w/fix"))
    }

    // ready outside git: branch and head stay nil, and no status or HEAD call is made.
    do {
        let (store, id) = try cliTask(in: base, status: .working)
        let runner = RecordingRunner(respond: gitAnswers(inside: false))
        let result = runCLI(["ready"], environment: cliEnvironment(id: id, store: store), directory: "/plain", runner: runner)
        let saved = try store.read(id: id)
        outcomes.append(expectEqual("task cli: ready outside git exits 0", result.exitCode, 0))
        outcomes.append(expectEqual("task cli: ready outside git prints the message without a branch",
                                    result.stdout, "Task \"Fix login\" is now To be merged.\n"))
        outcomes.append(expectEqual("task cli: ready outside git saves nil branch and head",
                                    [saved.status.rawValue, saved.branch ?? "nil", saved.head ?? "nil"],
                                    ["review", "nil", "nil"]))
        let gitArguments = runner.calls.map(\.arguments)
        outcomes.append(expect("task cli: ready outside git runs no status or HEAD call",
                               !gitArguments.contains { $0.contains("status") || $0.last == "HEAD" },
                               "git calls: \(gitArguments)"))
    }

    // ready refused with a dirty tree: exit 1, the message, and the card byte-for-byte unchanged.
    do {
        let (store, id) = try cliTask(in: base, status: .working)
        let before = try store.read(id: id)
        let runner = RecordingRunner(respond: gitAnswers(dirty: " M Sources/a.swift\n"))
        let result = runCLI(["ready"], environment: cliEnvironment(id: id, store: store), runner: runner)
        outcomes.append(expectEqual("task cli: ready with a dirty tree exits 1", result.exitCode, 1))
        outcomes.append(expect("task cli: ready with a dirty tree says to commit first",
                               result.stderr.hasPrefix("agentic-task: the worktree has uncommitted changes; commit them"),
                               "stderr was \(result.stderr)"))
        outcomes.append(expect("task cli: ready with a dirty tree is one stderr line", isOneErrorLine(result),
                               "stderr was \(result.stderr)"))
        outcomes.append(expectEqual("task cli: ready with a dirty tree leaves the card unchanged",
                                    try store.read(id: id), before))
    }

    // A failing git call: exit 1, one line naming the call, the card unchanged.
    do {
        let (store, id) = try cliTask(in: base, status: .working)
        let before = try store.read(id: id)
        let runner = RecordingRunner(respond: gitAnswers(failing: "--abbrev-ref"))
        let result = runCLI(["ready"], environment: cliEnvironment(id: id, store: store), runner: runner)
        outcomes.append(expectEqual("task cli: a failing git call exits 1", result.exitCode, 1))
        outcomes.append(expect("task cli: a failing git call names the call",
                               result.stderr.hasPrefix("agentic-task: git rev-parse --abbrev-ref HEAD failed: fatal: broken second line"),
                               "stderr was \(result.stderr)"))
        outcomes.append(expect("task cli: a failing git call is one stderr line", isOneErrorLine(result),
                               "stderr was \(result.stderr)"))
        outcomes.append(expectEqual("task cli: a failing git call leaves the card unchanged",
                                    try store.read(id: id), before))
    }
    return outcomes
}


/// The refusals of ready and done, done, and show.
private func taskCLIRefusalChecks(_ base: URL) throws -> [Outcome] {
    var outcomes = [Outcome]()
    // ready and done refused from the statuses they do not allow: the card unchanged, the status named.
    for (status, command) in [(TaskStatus.todo, "ready"), (.todo, "done"), (.done, "ready"), (.done, "done")] {
        let (store, id) = try cliTask(in: base, status: status)
        let before = try store.read(id: id)
        let runner = RecordingRunner(respond: gitAnswers())
        let result = runCLI([command], environment: cliEnvironment(id: id, store: store), runner: runner)
        let label = "task cli: \(command) from \(status.rawValue)"
        outcomes.append(expectEqual("\(label) is refused with exit 1", result.exitCode, 1))
        outcomes.append(expect("\(label) names the status",
                               result.stderr.hasPrefix("agentic-task: cannot run `\(command)` while the task is \(status.rawValue);"),
                               "stderr was \(result.stderr)"))
        outcomes.append(expect("\(label) is one stderr line", isOneErrorLine(result), "stderr was \(result.stderr)"))
        outcomes.append(expectEqual("\(label) leaves the card unchanged", try store.read(id: id), before))
        outcomes.append(expect("\(label) runs no git call", runner.calls.isEmpty, "git calls: \(runner.calls.map(\.arguments))"))
    }

    // done from working and from review.
    for status in [TaskStatus.working, .review] {
        let (store, id) = try cliTask(in: base, status: status)
        let result = runCLI(["done"], environment: cliEnvironment(id: id, store: store), runner: RecordingRunner())
        outcomes.append(expectEqual("task cli: done from \(status.rawValue) exits 0", result.exitCode, 0))
        outcomes.append(expectEqual("task cli: done from \(status.rawValue) prints one line",
                                    result.stdout, "Task \"Fix login\" is now Done.\n"))
        outcomes.append(expectEqual("task cli: done from \(status.rawValue) saves status done",
                                    try store.read(id: id).status, .done))
    }

    // show: the four lines, exit 0, the card unchanged.
    do {
        let (store, id) = try cliTask(in: base, status: .working)
        let before = try store.read(id: id)
        let result = runCLI(["show"], environment: cliEnvironment(id: id, store: store), runner: RecordingRunner())
        outcomes.append(expectEqual("task cli: show prints the title, status, branch and worktree",
                                    result.stdout,
                                    "title: Fix login\nstatus: working\nbranch: task/fix\nworktree: /w/fix\n"))
        outcomes.append(expect("task cli: show exits 0 with no stderr", result.exitCode == 0 && result.stderr.isEmpty,
                               "exit \(result.exitCode), stderr \(result.stderr)"))
        outcomes.append(expectEqual("task cli: show leaves the card unchanged", try store.read(id: id), before))
    }
    return outcomes
}


/// Missing, hostile, unknown and corrupt task ids, each refused with no write.
private func taskCLIIdentityChecks(_ base: URL) throws -> [Outcome] {
    var outcomes = [Outcome]()
    // Missing and hostile ids: exit 1, one line, nothing written to the folder.
    do {
        let (store, _) = try cliTask(in: base, status: .working)
        let listing = try FileManager.default.contentsOfDirectory(atPath: store.directory.path)
        let runner = RecordingRunner(respond: gitAnswers())
        let missing = runCLI(["show"], environment: ["AGENTIC_TASKS_DIR": store.directory.path], runner: runner)
        outcomes.append(expectEqual("task cli: a missing AGENTIC_TASK exits 1", missing.exitCode, 1))
        outcomes.append(expect("task cli: a missing AGENTIC_TASK says to run it from the tmux window",
                               missing.stderr.hasPrefix("agentic-task: AGENTIC_TASK is not set; run this from the tmux window the Agentic board opened"),
                               "stderr was \(missing.stderr)"))
        for hostile in ["../../etc/passwd", "t1/../x", "a\nb", "T20261119-143200-ab12", "t" + String(repeating: "a", count: 64)] {
            let result = runCLI(["ready"], environment: ["AGENTIC_TASK": hostile, "AGENTIC_TASKS_DIR": store.directory.path], runner: runner)
            outcomes.append(expect("task cli: hostile id \(hostile.debugDescription) exits 1 with one line",
                                   result.exitCode == 1 && result.stderr.hasPrefix("agentic-task: AGENTIC_TASK is not a valid task id;") && isOneErrorLine(result),
                                   "exit \(result.exitCode), stderr \(result.stderr)"))
        }
        let after = try FileManager.default.contentsOfDirectory(atPath: store.directory.path)
        outcomes.append(expect("task cli: refused ids write nothing and no git call runs",
                               after == listing && runner.calls.isEmpty, "folder \(after), git calls \(runner.calls.count)"))
    }

    // Unknown task and corrupt task file: exit 1, one line, the file left as it was.
    do {
        let (store, _) = try cliTask(in: base, status: .working)
        let unknown = runCLI(["show"], environment: ["AGENTIC_TASK": "t20000101-000000-0000", "AGENTIC_TASKS_DIR": store.directory.path], runner: RecordingRunner())
        outcomes.append(expect("task cli: an unknown task exits 1 with the message",
                               unknown.exitCode == 1 && unknown.stderr.hasPrefix("agentic-task: no task t20000101-000000-0000 is in ") && isOneErrorLine(unknown),
                               "exit \(unknown.exitCode), stderr \(unknown.stderr)"))
        let corruptID = "t20260101-000000-beef"
        let corruptURL = store.directory.appendingPathComponent(corruptID + ".md")
        let garbage = Data("not a task\n".utf8)
        try garbage.write(to: corruptURL)
        let corrupt = runCLI(["done"], environment: ["AGENTIC_TASK": corruptID, "AGENTIC_TASKS_DIR": store.directory.path], runner: RecordingRunner())
        outcomes.append(expect("task cli: a corrupt task file exits 1 with the file name",
                               corrupt.exitCode == 1 && corrupt.stderr.hasPrefix("agentic-task: the task file \(corruptID).md cannot be read as a task") && isOneErrorLine(corrupt),
                               "exit \(corrupt.exitCode), stderr \(corrupt.stderr)"))
        outcomes.append(expectEqual("task cli: a corrupt task file is left byte for byte",
                                    try Data(contentsOf: corruptURL), garbage))
    }

    // Unknown command and options: exit 2, one line, and no task needed.
    let usageErrors: [(arguments: [String], prefix: String)] = [
        (["frobnicate"], "agentic-task: unknown command \"frobnicate\";"),
        (["ready", "--force"], "agentic-task: unexpected argument \"--force\";"),
        (["ready", "--note"], "agentic-task: --note needs the text of the note"),
        (["ready", "--note", "a", "b"], "agentic-task: unexpected argument \"b\";"),
        (["done", "now"], "agentic-task: unexpected argument \"now\";"),
        (["show", "--json"], "agentic-task: unexpected argument \"--json\";"),
    ]
    for row in usageErrors {
        let result = runCLI(row.arguments, environment: [:], runner: RecordingRunner())
        outcomes.append(expect("task cli: \(row.arguments.joined(separator: " ")) exits 2 with one line",
                               result.exitCode == 2 && result.stderr.hasPrefix(row.prefix) && isOneErrorLine(result),
                               "exit \(result.exitCode), stderr \(result.stderr)"))
    }
    return outcomes
}


/// Unknown commands and options, help, and AGENTIC_TASKS_DIR.
private func taskCLIUsageChecks(_ base: URL) throws -> [Outcome] {
    var outcomes = [Outcome]()
    // Help and no arguments print the usage on stdout: 0 for help, 2 for no arguments.
    for arguments in [["help"], ["--help"], ["-h"]] {
        let result = runCLI(arguments, environment: [:], runner: RecordingRunner())
        outcomes.append(expect("task cli: \(arguments[0]) prints the usage and exits 0",
                               result.exitCode == 0 && result.stdout.hasPrefix("Usage: agentic-task <command>") && result.stderr.isEmpty,
                               "exit \(result.exitCode)"))
    }
    let noArguments = runCLI([], environment: [:], runner: RecordingRunner())
    outcomes.append(expect("task cli: no arguments prints the usage on stdout and exits 2",
                           noArguments.exitCode == 2 && noArguments.stdout == TaskCLI.usage + "\n",
                           "exit \(noArguments.exitCode)"))

    // AGENTIC_TASKS_DIR is read; an empty one falls back to the app's folder.
    do {
        let (store, id) = try cliTask(in: base, status: .working)
        let shown = runCLI(["show"], environment: ["AGENTIC_TASK": id, "AGENTIC_TASKS_DIR": store.directory.path], runner: RecordingRunner())
        outcomes.append(expect("task cli: AGENTIC_TASKS_DIR is the folder read",
                               shown.exitCode == 0 && shown.stdout.hasPrefix("title: Fix login"),
                               "exit \(shown.exitCode), stderr \(shown.stderr)"))
        let fallback = runCLI(["show"], environment: ["AGENTIC_TASK": id, "AGENTIC_TASKS_DIR": ""], runner: RecordingRunner())
        outcomes.append(expect("task cli: an empty AGENTIC_TASKS_DIR falls back to the app's folder",
                               fallback.exitCode == 1 && fallback.stderr.contains(TaskStore.defaultDirectory.path),
                               "exit \(fallback.exitCode), stderr \(fallback.stderr)"))
    }
    return outcomes
}
