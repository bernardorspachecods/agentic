import Foundation
import AgenticCore

/// A process runner that starts nothing: it records each call and answers with `respond`.
final class RecordingRunner: ProcessRunning, @unchecked Sendable {
    struct Call: Equatable {
        let executable: URL
        let arguments: [String]
        let environment: [String: String]
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    private let respond: @Sendable ([String]) -> ProcessResult

    init(respond: @escaping @Sendable ([String]) -> ProcessResult = { _ in
        ProcessResult(status: 0, stdout: "", stderr: "")
    }) {
        self.respond = respond
    }

    var calls: [Call] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        lock.lock()
        recorded.append(Call(executable: executable, arguments: arguments, environment: environment))
        lock.unlock()
        return respond(arguments)
    }
}

/// The tmux subcommand of a call, skipping the `-L <socket>` prefix.
func tmuxSubcommand(_ arguments: [String]) -> String {
    let rest = arguments.first == "-L" ? Array(arguments.dropFirst(2)) : arguments
    return rest.first ?? ""
}

/// A binary that exists and is executable, so the launcher's own check passes without tmux.
let fakeTmuxURL = URL(fileURLWithPath: "/bin/sh")

/// The subcommands the launcher is allowed to issue (`list-panes` only reads).
let launcherSubcommands: Set<String> = [
    "has-session", "new-session", "new-window", "send-keys", "list-clients", "list-panes",
]
