import Foundation
import AgenticCore

/// Records every call and answers with `answer`. It never starts a process.
final class HomelabFake: InputProcessRunning, @unchecked Sendable {
    struct Call {
        let executable: URL
        let arguments: [String]
        let environment: [String: String]
        let input: Data
        let timeout: TimeInterval
    }

    private let lock = NSLock()
    private var recorded: [Call] = []
    private let answer: @Sendable () throws -> ProcessResult

    init(answer: @escaping @Sendable () throws -> ProcessResult) {
        self.answer = answer
    }

    convenience init(status: Int32 = 0, stdout: String = "", stderr: String = "") {
        self.init { ProcessResult(status: status, stdout: stdout, stderr: stderr) }
    }

    var calls: [Call] {
        lock.withLock { recorded }
    }

    func run(
        _ executable: URL, arguments: [String], environment: [String: String], input: Data, timeout: TimeInterval
    ) async throws -> ProcessResult {
        lock.withLock {
            recorded.append(Call(executable: executable, arguments: arguments, environment: environment,
                                 input: input, timeout: timeout))
        }
        return try answer()
    }
}

/// A client whose command is `runner`. The executable only has to be a runnable file; it is never started.
func homelabClient(_ runner: any InputProcessRunning, installed: Bool = true) -> LocalModelClient {
    LocalModelClient(
        entry: VoiceFiler.entry, folder: URL(fileURLWithPath: "/Sample/Resources", isDirectory: true),
        locate: { installed ? URL(fileURLWithPath: "/bin/sh") : nil },
        runner: runner, environment: { ["PATH": "/usr/bin:/bin"] }
    )
}

/// The error `body` throws, or nil when it returns.
func thrownError<T>(_ body: () async throws -> T) async -> Error? {
    do {
        _ = try await body()
        return nil
    } catch {
        return error
    }
}

/// The JSON object a recorded call sent on standard input, or empty when it has none.
func sentObject(_ call: HomelabFake.Call?) -> [String: Any] {
    guard let input = call?.input,
          let object = try? JSONSerialization.jsonObject(with: input) as? [String: Any] else { return [:] }
    return object
}

private func sampleRequest(think: String? = "low") -> LocalModelRequest {
    LocalModelRequest(
        prompt: "Say ok.", schema: Data(#"{"type":"object"}"#.utf8), think: think, contextLength: 4096, temperature: 0
    )
}

private func reply(_ homelab: String) -> String {
    #"{"model":"m","response":"{\"ok\":true}\n","thinking":"x","done":true,"homelab":\#(homelab)}"# + "\n"
}

private let devlabReply = reply(#"{"host":"devlab","model":"gpt-oss:20b","fallback":false}"#)

/// `LocalModelClient` with a fake command: the call, the body, the reply and each exit code.
func localModelClientChecks() async throws -> [Outcome] {
    var outcomes = [Outcome]()

    let fake = HomelabFake(stdout: devlabReply)
    let answer = try await homelabClient(fake).generate(sampleRequest())
    let call = fake.calls.first
    outcomes.append(expectEqual("local model client: the model's json text is returned", answer.json, "{\"ok\":true}\n"))
    outcomes.append(expectEqual("local model client: what answered is returned", answer.source,
                                LocalModelSource(host: "devlab", model: "gpt-oss:20b", isFallback: false)))
    outcomes.append(expectEqual("local model client: the located command is run", call?.executable.path, "/bin/sh"))
    outcomes.append(expectEqual("local model client: the arguments name the entry and the folder",
                                call?.arguments, ["llm", "filing", "--repo", "/Sample/Resources"]))
    outcomes.append(expectEqual("local model client: the environment is passed",
                                call?.environment, ["PATH": "/usr/bin:/bin"]))
    outcomes.append(expectEqual("local model client: the call has a limit of 180 seconds", call?.timeout, 180))

    let body = sentObject(call)
    outcomes.append(expectEqual("local model client: the body has the prompt, format, options and think only",
                                body.keys.sorted(), ["format", "options", "prompt", "think"]))
    outcomes.append(expectEqual("local model client: the body carries the prompt", body["prompt"] as? String, "Say ok."))
    outcomes.append(expectEqual("local model client: the body carries think", body["think"] as? String, "low"))
    let options = body["options"] as? [String: Any]
    outcomes.append(expectEqual("local model client: the body carries the context length",
                                options?["num_ctx"] as? Int, 4096))
    outcomes.append(expectEqual("local model client: the body carries the temperature",
                                options?["temperature"] as? Double, 0))
    outcomes.append(expectEqual("local model client: the body carries the schema as format",
                                (body["format"] as? [String: Any])?["type"] as? String, "object"))
    let unthinking = HomelabFake(stdout: devlabReply)
    _ = try await homelabClient(unthinking).generate(sampleRequest(think: nil))
    outcomes.append(expect("local model client: no think level leaves think out",
                           sentObject(unthinking.calls.first)["think"] == nil))

    let fallback = HomelabFake(stdout: reply(#"{"host":"mac","model":"qwen3:8b","fallback":true}"#))
    let fallbackSource = try await homelabClient(fallback).generate(sampleRequest()).source
    outcomes.append(expectEqual("local model client: the fallback's answer says so", fallbackSource,
                                LocalModelSource(host: "mac", model: "qwen3:8b", isFallback: true)))
    outcomes.append(expectEqual("local model client: the fallback is shown with its model",
                                fallbackSource.label, "Mac (qwen3:8b)"))
    outcomes.append(expectEqual("local model client: the first machine is shown without its model",
                                answer.source.label, "devlab"))

    return try await outcomes + localModelFailureChecks()
}

/// What each way to fail becomes, and that nothing is sent twice.
private func localModelFailureChecks() async throws -> [Outcome] {
    var outcomes = [Outcome]()
    let cases: [(String, HomelabFake, LocalModelError)] = [
        ("exit 2 is refused, with the reason", HomelabFake(status: 2, stderr: "homelab: no entry filing\n"),
         .refused("no entry filing")),
        ("exit 3 is noModelAvailable", HomelabFake(status: 3, stderr: "homelab: a\nhomelab: b\n"), .noModelAvailable),
        ("exit 4 is modelMissing", HomelabFake(status: 4), .modelMissing),
        ("exit 5 is requestFailed", HomelabFake(status: 5), .requestFailed),
        ("exit 130 is requestFailed", HomelabFake(status: 130), .requestFailed),
        ("an unknown exit is requestFailed", HomelabFake(status: 1), .requestFailed),
        ("a failed exit with a reply is still a failure", HomelabFake(status: 5, stdout: devlabReply), .requestFailed),
        ("an unreadable reply is requestFailed", HomelabFake(stdout: "not json"), .requestFailed),
        ("a reply that names no machine is requestFailed", HomelabFake(stdout: #"{"response":"{}"}"#), .requestFailed),
        ("a timeout is requestFailed", HomelabFake { throw ProcessTimedOut() }, .requestFailed),
        ("a command that cannot start is notInstalled", HomelabFake { throw CheckFailure(message: "start") },
         .notInstalled),
    ]
    for (name, fake, expected) in cases {
        let error = await thrownError { try await homelabClient(fake).generate(sampleRequest()) }
        outcomes.append(expectEqual("local model client: \(name)", error as? LocalModelError, expected))
        outcomes.append(expectEqual("local model client: \(name), sent once", fake.calls.count, 1))
    }
    let cancelled = HomelabFake { throw CancellationError() }
    let cancelError = await thrownError { try await homelabClient(cancelled).generate(sampleRequest()) }
    outcomes.append(expect("local model client: a cancelled call stays a cancellation", cancelError is CancellationError))
    let missing = HomelabFake(stdout: devlabReply)
    let missingError = await thrownError { try await homelabClient(missing, installed: false).generate(sampleRequest()) }
    outcomes.append(expectEqual("local model client: a missing command is notInstalled",
                                missingError as? LocalModelError, .notInstalled))
    outcomes.append(expectEqual("local model client: a missing command starts nothing", missing.calls.count, 0))
    return outcomes
}

/// The `homelab.toml` the app ships, read as text: it must declare the entry the app asks, with a `timeout` the
/// app's own limit leaves room for. And where the command is looked for.
func homelabFileChecks() -> [Outcome] {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let lines = (contents(root.appendingPathComponent("homelab.toml")) ?? "").components(separatedBy: "\n")
    let timeout = lines.first { $0.hasPrefix("timeout = ") }.flatMap { TimeInterval($0.dropFirst("timeout = ".count)) }
    let buildScript = contents(root.appendingPathComponent("scripts/build-app.sh")) ?? ""
    return [
        expect("homelab file: it declares the entry the filer asks", lines.contains("[llm.\(VoiceFiler.entry)]")),
        expect("homelab file: its timeout ends before the app's own limit",
               timeout.map { $0 < LocalModelClient.callTimeout } ?? false,
               "timeout is \(timeout.map { "\($0)" } ?? "unset")"),
        expect("homelab file: the build copies it into the app's resources",
               buildScript.contains("/homelab.toml\" \"$app_bundle/Contents/Resources/homelab.toml\"")),
        expectEqual("homelab locator: candidates, the user's folder first",
                    HomelabLocator.candidates(home: "/Sample/home"),
                    ["/Sample/home/.local/bin/homelab", "/opt/homebrew/bin/homelab", "/usr/local/bin/homelab"]),
    ]
}
