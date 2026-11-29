import Foundation

/// The local model hosts Agentic asks, in the order they are tried. The two addresses are constants
/// here and nowhere else.
public enum LocalModelHost: Sendable, Equatable {
    case devlab
    case mac

    public var baseURL: URL {
        switch self {
        case .devlab: URL(string: "http://100.114.139.82:11434")!
        case .mac: URL(string: "http://localhost:11434")!
        }
    }

    public var label: String {
        switch self {
        case .devlab: "devlab"
        case .mac: "Mac"
        }
    }
}

/// One structured request to a local model. The client knows nothing about what the prompt asks for.
public struct LocalModelRequest: Sendable {
    public let model: String
    public let prompt: String
    /// The JSON schema of the answer, as JSON data; sent as Ollama's `format`.
    public let schema: Data
    /// Ollama's `think` level, for example `"low"` for gpt-oss. Nil leaves it out.
    public let think: String?
    public let contextLength: Int
    public let temperature: Double

    public init(model: String, prompt: String, schema: Data, think: String?, contextLength: Int, temperature: Double) {
        self.model = model
        self.prompt = prompt
        self.schema = schema
        self.think = think
        self.contextLength = contextLength
        self.temperature = temperature
    }
}

/// A failure of a local model request. `requestFailed` carries a short detail, never the prompt.
public enum LocalModelError: Error, Equatable {
    /// Neither host answered.
    case noModelAvailable
    /// The host answered, but does not have the model.
    case modelMissing(host: LocalModelHost, model: String)
    /// The host answered with an error, or no usable reply.
    case requestFailed(host: LocalModelHost, detail: String)
}

/// Sends one HTTP request and returns its body and response. The client depends on this seam only,
/// so checks can answer with a fake and never open a connection.
public protocol LocalModelTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// The transport backed by `URLSession`.
public struct URLSessionTransport: LocalModelTransport {
    let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }
}

/// Asks a local Ollama model for a structured answer. It tries devlab first and the Mac second, and
/// uses the first host that answers its version probe.
public struct LocalModelClient: Sendable {
    static let probeTimeout: TimeInterval = 1
    static let generateTimeout: TimeInterval = 120
    /// Short on the Mac, so the Mac is not kept busy; devlab keeps its default.
    static let macKeepAlive = "30s"

    let transport: any LocalModelTransport

    public init(transport: any LocalModelTransport = URLSessionTransport()) {
        self.transport = transport
    }

    /// The model's JSON text and the host it ran on.
    public func generate(_ request: LocalModelRequest) async throws -> (json: String, host: LocalModelHost) {
        let host = try await chooseHost()
        var urlRequest = URLRequest(url: host.baseURL.appendingPathComponent("api/generate"))
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = Self.requestBody(request, host: host)
        urlRequest.timeoutInterval = Self.generateTimeout
        let (data, response) = try await send(urlRequest, to: host)
        if response.statusCode == 404, isMissingModelAnswer(data) {
            throw LocalModelError.modelMissing(host: host, model: request.model)
        }
        guard response.statusCode == 200 else {
            throw LocalModelError.requestFailed(host: host, detail: "HTTP \(response.statusCode)")
        }
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data) else {
            throw LocalModelError.requestFailed(host: host, detail: "unreadable reply")
        }
        return (reply.response, host)
    }

    /// The body of one `/api/generate` call. Pure: the host decides only `keep_alive`.
    static func requestBody(_ request: LocalModelRequest, host: LocalModelHost) -> Data {
        let format = (try? JSONSerialization.jsonObject(with: request.schema)) ?? [String: Any]()
        let options: [String: Any] = ["num_ctx": request.contextLength, "temperature": request.temperature]
        var body: [String: Any] = [
            "model": request.model,
            "prompt": request.prompt,
            "stream": false,
            "format": format,
            "options": options,
        ]
        if let think = request.think {
            body["think"] = think
        }
        if host == .mac {
            body["keep_alive"] = macKeepAlive
        }
        return (try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])) ?? Data()
    }

    // MARK: - Private

    /// The reply of `/api/generate` with `stream` false: the model's text is in `response`.
    private struct Reply: Decodable {
        let response: String
    }

    private static func isMissingModel(_ text: String) -> Bool {
        let lowered = text.lowercased()
        return lowered.contains("model") && lowered.contains("not found")
    }

    private func isMissingModelAnswer(_ data: Data) -> Bool {
        Self.isMissingModel(String(decoding: data, as: UTF8.self))
    }

    private func chooseHost() async throws -> LocalModelHost {
        for host in [LocalModelHost.devlab, .mac] {
            if await answers(host) { return host }
        }
        throw LocalModelError.noModelAvailable
    }

    private func answers(_ host: LocalModelHost) async -> Bool {
        var probe = URLRequest(url: host.baseURL.appendingPathComponent("api/version"))
        probe.timeoutInterval = Self.probeTimeout
        do {
            let (_, response) = try await transport.send(probe)
            return response.statusCode == 200
        } catch {
            return false
        }
    }

    private func send(_ urlRequest: URLRequest, to host: LocalModelHost) async throws -> (Data, HTTPURLResponse) {
        do {
            return try await transport.send(urlRequest)
        } catch {
            throw LocalModelError.requestFailed(host: host, detail: "no answer")
        }
    }
}
