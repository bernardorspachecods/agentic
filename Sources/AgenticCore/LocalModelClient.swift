import Foundation

/// One structured request to a local model. The client knows nothing about what the prompt asks for, and the
/// request names no model: the entry of `homelab.toml` does.
public struct LocalModelRequest: Sendable {
    public let prompt: String
    /// The JSON schema of the answer, as JSON data; sent as Ollama's `format`.
    public let schema: Data
    /// Ollama's `think` level, for example `"low"` for gpt-oss. Nil leaves it out.
    public let think: String?
    public let contextLength: Int
    public let temperature: Double

    public init(prompt: String, schema: Data, think: String?, contextLength: Int, temperature: Double) {
        self.prompt = prompt
        self.schema = schema
        self.think = think
        self.contextLength = contextLength
        self.temperature = temperature
    }
}

/// The machine and the model that answered, as `homelab` named them.
public struct LocalModelSource: Sendable, Equatable, Decodable {
    public let host: String
    public let model: String
    /// The declared fallback answered, not the machine asked first.
    public let isFallback: Bool

    public init(host: String, model: String, isFallback: Bool) {
        self.host = host
        self.model = model
        self.isFallback = isFallback
    }

    /// How the source is shown: the machine, and the model too when the fallback answered, since it is a
    /// weaker one.
    public var label: String {
        let machine = host == "mac" ? "Mac" : host
        return isFallback ? "\(machine) (\(model))" : machine
    }

    private enum CodingKeys: String, CodingKey {
        case host, model
        case isFallback = "fallback"
    }
}

/// A failure of a local model request. No case carries the prompt or the answer.
public enum LocalModelError: Error, Equatable {
    /// The `homelab` command is not installed, or could not be started.
    case notInstalled
    /// `homelab` refused the call or the file, with its own line on why. A bug in the app or in `homelab.toml`.
    case refused(String)
    /// The machine asked last does not answer. Nothing ran.
    case noModelAvailable
    /// The machine asked last answers without the model. Nothing ran.
    case modelMissing
    /// The request was sent and failed, or its reply is not usable. The model may have run.
    case requestFailed
}

/// Asks a local model for a structured answer through `homelab llm`, which owns the machines, the probes and
/// the fallback. What it relies on is the contract of the `homelab` command, `cli/contract.md` in that repository.
public struct LocalModelClient: Sendable {
    /// The limit of the whole call. Longer than the entry's own `timeout`, which starts after `homelab` has
    /// found a machine: this one only ends a command that hangs.
    public static let callTimeout: TimeInterval = 180

    /// The `[llm.NAME]` entry of `homelab.toml`.
    let entry: String
    /// Where `homelab` starts looking for `homelab.toml`.
    let folder: URL
    let locate: @Sendable () -> URL?
    let runner: any InputProcessRunning
    let environment: @Sendable () -> [String: String]

    public init(
        entry: String,
        folder: URL,
        locate: @escaping @Sendable () -> URL? = { HomelabLocator.find() },
        runner: any InputProcessRunning = FoundationProcessRunner(),
        environment: @escaping @Sendable () -> [String: String] = { ProcessInfo.processInfo.environment }
    ) {
        self.entry = entry
        self.folder = folder
        self.locate = locate
        self.runner = runner
        self.environment = environment
    }

    /// The model's JSON text and what answered. The request is sent once and never repeated. Cancelling the
    /// task stops the command and throws `CancellationError`.
    public func generate(_ request: LocalModelRequest) async throws -> (json: String, source: LocalModelSource) {
        guard let executable = locate(), ExecutableFile.isRunnable(executable) else { throw LocalModelError.notInstalled }
        let result: ProcessResult
        do {
            result = try await runner.run(
                executable, arguments: ["llm", entry, "--repo", folder.path], environment: environment(),
                input: Self.body(request), timeout: Self.callTimeout
            )
        } catch let error as CancellationError {
            throw error
        } catch is ProcessTimedOut {
            throw LocalModelError.requestFailed
        } catch {
            throw LocalModelError.notInstalled
        }
        switch result.status {
        case 0: break
        case 2: throw LocalModelError.refused(Self.reason(result.stderr))
        case 3: throw LocalModelError.noModelAvailable
        case 4: throw LocalModelError.modelMissing
        default: throw LocalModelError.requestFailed
        }
        guard let reply = try? JSONDecoder().decode(Reply.self, from: Data(result.stdout.utf8)) else {
            throw LocalModelError.requestFailed
        }
        return (reply.response, reply.homelab)
    }

    // MARK: - Private

    /// The part of the reply the app reads; Ollama's other keys differ between models.
    private struct Reply: Decodable {
        let response: String
        let homelab: LocalModelSource
    }

    private static func body(_ request: LocalModelRequest) throws -> Data {
        var body: [String: Any] = [
            "prompt": request.prompt,
            "format": try JSONSerialization.jsonObject(with: request.schema),
            "options": ["num_ctx": request.contextLength, "temperature": request.temperature],
        ]
        if let think = request.think {
            body["think"] = think
        }
        return try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
    }

    /// The last line of standard error, the one of the machine asked last, without the `homelab: ` prefix.
    private static func reason(_ stderr: String) -> String {
        let line = stderr.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .last { !$0.isEmpty } ?? ""
        return line.hasPrefix("homelab: ") ? String(line.dropFirst("homelab: ".count)) : line
    }
}
