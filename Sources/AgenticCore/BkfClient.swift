import Foundation

public struct BkfClient: Sendable {
    public let timeout: TimeInterval

    let locate: @Sendable () -> URL?
    let runner: any ProcessRunning
    let path: @Sendable () -> String
    let baseEnvironment: @Sendable () -> [String: String]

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

    public func list() throws -> BkfTaskListing {
        let text = try run(["task", "list", "--json"])
        return try parse(text, BkfTaskListing.decode)
    }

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

    public func mergeStatus() throws -> BkfMergeStatus {
        let text = try run(["merge", "status", "--json"])
        return try parse(text, BkfMergeStatus.decode)
    }

    public func mergeLeave(id: String) throws {
        _ = try run(["merge", "leave", "--task", try Self.checkedID(id)])
    }

    public func askToMerge(id: String) throws {
        try send(id: id, text: MergeQueueText.asked)
    }

    public func leaveMergeAndTell(id: String) throws {
        try mergeLeave(id: id)
        try send(id: id, text: MergeQueueText.left)
    }

    public func send(id: String, text: String) throws {
        guard !text.hasPrefix("-") else { throw BkfError.usage("message starts with a dash") }
        _ = try run(["task", "send", "--text", text, try Self.checkedID(id)])
    }

    public func delete(id: String) throws {
        _ = try run(["task", "delete", try Self.checkedID(id)])
    }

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

    public func sessionName(forRepoAt dir: String) throws -> String {
        let text = try run(["launch", "--session-name", "--dir", dir])
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw BkfError.badOutput("bkf printed no session name") }
        return name
    }

    func run(_ arguments: [String]) throws -> String {
        guard let executable = locate(), ExecutableFile.isRunnable(executable) else { throw BkfError.notInstalled }
        var environment = baseEnvironment()
        environment["PATH"] = path()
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

    static func message(_ stderr: String) -> String {
        let line = stderr.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
        for prefix in ["bkf task: ", "bkf launch: "] where line.hasPrefix(prefix) {
            return String(line.dropFirst(prefix.count))
        }
        return line.isEmpty ? "bkf printed no message" : line
    }

    static func checkedID(_ id: String) throws -> String {
        guard !id.isEmpty, !id.hasPrefix("-") else { throw BkfError.usage("task id is empty or starts with a dash") }
        return id
    }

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
