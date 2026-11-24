import Foundation

/// Reads and changes agent tasks and opens sessions by running the `bkf` command. The app never
/// touches the task store itself. Every call is an argument array run through `runner` with the
/// login `PATH`, never through a shell, and each one is refused before any process starts when the
/// executable is missing.
public struct BkfClient: Sendable {
    /// The seconds a `bkf` call gets before it is terminated.
    public let timeout: TimeInterval

    /// Finds `bkf` each time a command runs, so a `bkf` installed while the app runs is used without a relaunch.
    let locate: @Sendable () -> URL?
    let runner: any ProcessRunning
    let path: @Sendable () -> String
    let baseEnvironment: @Sendable () -> [String: String]

    /// - Parameter locate: returns the `bkf` executable, or nil when none is installed. Called at every
    ///   command, so the default finds `bkf` on each call.
    public init(
        locate: @escaping @Sendable () -> URL? = { BkfLocator.find() },
        runner: any ProcessRunning = FoundationProcessRunner(),
        timeout: TimeInterval = 20,
        path: @escaping @Sendable () -> String = { LoginShellPath.value },
        environment: @escaping @Sendable () -> [String: String] = { ProcessInfo.processInfo.environment }
    ) {
        self.locate = locate
        self.runner = runner
        self.timeout = timeout
        self.path = path
        self.baseEnvironment = environment
    }

    /// `bkf task list --json`: the store, its generation and every task.
    public func list() throws -> BkfTaskListing {
        let text = try run(["task", "list", "--json"])
        return try parse(text, BkfTaskListing.decode)
    }

    /// `bkf task new`: a new task in `repoPath`. The body goes through a temporary file, removed
    /// when the call returns. `source` and `kind` are passed only when set.
    public func create(
        repoPath: String, title: String, body: String = "", source: String? = nil, kind: BkfKind? = nil
    ) throws -> BkfTask {
        let bodyFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("bkf-body-\(UUID().uuidString).md")
        try Data(body.utf8).write(to: bodyFile)
        defer { try? FileManager.default.removeItem(at: bodyFile) }
        var arguments = ["task", "new", "--repo", repoPath, "--title", title, "--body-file", bodyFile.path]
        if let source {
            arguments += ["--source", source]
        }
        if let kind {
            arguments += ["--kind", kind.wireName]
        }
        arguments += ["--no-parent", "--json"]
        let text = try run(arguments)
        return try parse(text) { data in
            let task = try JSONDecoder().decode(BkfTask.self, from: data)
            guard task.schema == BkfTaskListing.supportedSchema else { throw BkfError.unsupportedSchema(task.schema) }
            return task
        }
    }

    /// `bkf task edit ID`: changes a task title and body. The body goes through a temporary file,
    /// removed when the call returns. `bkf` decides whether the task is still editable.
    public func edit(id: String, title: String, body: String) throws -> BkfTask {
        let bodyFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("bkf-body-\(UUID().uuidString).md")
        try Data(body.utf8).write(to: bodyFile)
        defer { try? FileManager.default.removeItem(at: bodyFile) }
        let text = try run(["task", "edit", try Self.checkedID(id), "--title", title,
                            "--body-file", bodyFile.path, "--json"])
        return try parse(text) { data in
            let task = try JSONDecoder().decode(BkfTask.self, from: data)
            guard task.schema == BkfTaskListing.supportedSchema else { throw BkfError.unsupportedSchema(task.schema) }
            return task
        }
    }

    /// `bkf merge status --json`: every merge queue of the store. Read only.
    public func mergeStatus() throws -> BkfMergeStatus {
        let text = try run(["merge", "status", "--json"])
        return try parse(text, BkfMergeStatus.decode)
    }

    /// `bkf merge enter --task ID`: the task joins the merge queue.
    public func mergeEnter(id: String) throws {
        _ = try run(["merge", "enter", "--task", try Self.checkedID(id)])
    }

    /// `bkf merge leave --task ID`: the task leaves the merge queue.
    public func mergeLeave(id: String) throws {
        _ = try run(["merge", "leave", "--task", try Self.checkedID(id)])
    }

    /// Moves a task into the merge queue, then types `MergeQueueText.entered` into its window. The message is sent
    /// only after `bkf merge enter` succeeded; a failed enter throws before any message, and a failed message throws
    /// after the task has joined the queue, which stays.
    public func enterMergeAndTell(id: String) throws {
        try mergeEnter(id: id)
        try send(id: id, text: MergeQueueText.entered)
    }

    /// Takes a task out of the merge queue, then types `MergeQueueText.left` into its window. The same order and
    /// failure rules as `enterMergeAndTell`: a failed leave sends nothing, and a failed message does not undo the leave.
    public func leaveMergeAndTell(id: String) throws {
        try mergeLeave(id: id)
        try send(id: id, text: MergeQueueText.left)
    }

    /// `bkf task send --text TEXT ID`: types the text into the task's window, as the owner would. A text that
    /// starts with a dash is refused before any process starts, so it is never read as an option.
    public func send(id: String, text: String) throws {
        guard !text.hasPrefix("-") else { throw BkfError.usage("message starts with a dash") }
        _ = try run(["task", "send", "--text", text, try Self.checkedID(id)])
    }

    /// `bkf task delete ID`.
    public func delete(id: String) throws {
        _ = try run(["task", "delete", try Self.checkedID(id)])
    }

    /// `bkf launch AGENT --dir D ... --no-attach --json`: what the launch opened.
    public func launch(_ request: BkfLaunchRequest) throws -> BkfLaunchOutcome {
        var arguments = ["launch", request.agent.rawValue, "--dir", request.dir]
        if let task = request.task {
            arguments += ["--task", task]
        } else {
            arguments.append("--no-task")
        }
        if let promptFile = request.promptFile {
            arguments += ["--prompt-file", promptFile]
        }
        if let model = request.model {
            arguments += ["--model", model]
        }
        if let effort = request.effort {
            arguments += ["--effort", effort]
        }
        if let reviewer = request.reviewer {
            arguments += ["--reviewer", reviewer]
        }
        if request.remoteControl {
            arguments.append("--remote-control")
        }
        if let size = request.size {
            arguments += ["--size", "\(size.columns)x\(size.rows)"]
        }
        arguments += ["--no-attach", "--json"]
        let text = try run(arguments)
        return try parse(text) { try JSONDecoder().decode(BkfLaunchOutcome.self, from: $0) }
    }

    /// `bkf launch --session-name --dir D`: the tmux session name a launch in that folder would use.
    public func sessionName(forRepoAt dir: String) throws -> String {
        let text = try run(["launch", "--session-name", "--dir", dir])
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw BkfError.badOutput("bkf printed no session name") }
        return name
    }

    /// Runs `bkf` with `arguments` and returns its standard output, or the typed error for its status.
    func run(_ arguments: [String]) throws -> String {
        guard let executable = locate(), ExecutableFile.isRunnable(executable) else { throw BkfError.notInstalled }
        var environment = baseEnvironment()
        environment["PATH"] = path()
        // The app is never inside a tmux pane: whatever started it (a shell in tmux, say) must not make
        // `bkf` place the new window beside that pane's window instead of by the repo's rule.
        environment.removeValue(forKey: "TMUX")
        environment.removeValue(forKey: "TMUX_PANE")
        let result: ProcessResult
        do {
            result = try runner.run(executable, arguments: arguments, environment: environment, timeout: timeout)
        } catch is ProcessTimedOut {
            throw BkfError.timedOut
        } catch {
            throw BkfError.notInstalled
        }
        switch result.status {
        case 0:
            return result.stdout
        case 1:
            throw BkfError.refused(Self.message(result.stderr))
        case 2:
            throw BkfError.usage(Self.message(result.stderr))
        default:
            throw BkfError.badOutput("bkf exited with status \(result.status): \(Self.message(result.stderr))")
        }
    }

    /// The first non-empty line of standard error, without the `bkf task: ` or `bkf launch: ` prefix.
    static func message(_ stderr: String) -> String {
        let line = stderr.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
        for prefix in ["bkf task: ", "bkf launch: "] where line.hasPrefix(prefix) {
            return String(line.dropFirst(prefix.count))
        }
        return line.isEmpty ? "bkf printed no message" : line
    }

    /// A task id that cannot be read as an option. `bkf` also checks its ids; this stops a value
    /// such as `--all` from being taken as a flag before anything runs.
    static func checkedID(_ id: String) throws -> String {
        guard !id.isEmpty, !id.hasPrefix("-") else { throw BkfError.usage("task id is empty or starts with a dash") }
        return id
    }

    /// Decodes output with `read`. A `BkfError` from `read` passes through; any other decoding
    /// failure becomes `badOutput`, so a field the contract does not describe never reaches the app.
    func parse<T>(_ text: String, _ read: (Data) throws -> T) throws -> T {
        do {
            return try read(Data(text.utf8))
        } catch let error as BkfError {
            throw error
        } catch {
            throw BkfError.badOutput("bkf printed text that does not match the contract")
        }
    }
}
