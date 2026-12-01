import Foundation

public struct LocalModelRequest: Sendable {
    public let prompt: String
    public let schema: Data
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

public struct LocalModelSource: Sendable, Equatable, Decodable {
    public let host: String
    public let model: String
    public let isFallback: Bool

    public init(host: String, model: String, isFallback: Bool) {
        self.host = host
        self.model = model
        self.isFallback = isFallback
    }

    public var label: String {
        let machine = host == "mac" ? "Mac" : host
        return isFallback ? "\(machine) (\(model))" : machine
    }

    private enum CodingKeys: String, CodingKey {
        case host, model
        case isFallback = "fallback"
    }
}

public enum LocalModelError: Error, Equatable {
    case notInstalled
    case refused(String)
    case noModelAvailable
    case modelMissing
    case requestFailed
}

public struct LocalModelClient: Sendable {
    public static let callTimeout: TimeInterval = 180

    let entry: String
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

    private static func reason(_ stderr: String) -> String {
        let line = stderr.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .last { !$0.isEmpty } ?? ""
        return line.hasPrefix("homelab: ") ? String(line.dropFirst("homelab: ".count)) : line
    }
}
