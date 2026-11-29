import Foundation
import AgenticCore

/// Records every request and answers with `answer`. It never opens a connection.
final class OllamaFake: LocalModelTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [URLRequest] = []
    private let answer: @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)

    init(answer: @escaping @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)) {
        self.answer = answer
    }

    var requests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    /// The `/api/generate` calls only.
    var generateRequests: [URLRequest] {
        requests.filter { $0.url?.path == "/api/generate" }
    }

    func send(_ request: URLRequest) throws -> (Data, HTTPURLResponse) {
        lock.lock()
        recorded.append(request)
        lock.unlock()
        return try answer(request)
    }
}

/// Answers like Ollama on each host. `/api/version` answers 200 when the host is up; a host that is
/// down throws, as a silent host does. `/api/generate` answers with what `generate` returns.
func ollamaAnswer(devlabUp: Bool, macUp: Bool, generate: @escaping @Sendable () -> (Int, String))
    -> @Sendable (URLRequest) throws -> (Data, HTTPURLResponse) {
    { request in
        let up = request.url?.host == "100.114.139.82" ? devlabUp : macUp
        guard up else { throw CheckFailure(message: "host is silent") }
        if request.url?.path == "/api/version" {
            return try httpReply(request, 200, #"{"version":"0.0.0"}"#)
        }
        let (status, body) = generate()
        return try httpReply(request, status, body)
    }
}

func httpReply(_ request: URLRequest, _ status: Int, _ body: String) throws -> (Data, HTTPURLResponse) {
    guard let url = request.url,
          let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) else {
        throw CheckFailure(message: "no response")
    }
    return (Data(body.utf8), response)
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

/// The JSON object a recorded request sent, or empty when it has no body.
func sentObject(_ request: URLRequest?) -> [String: Any] {
    guard let body = request?.httpBody,
          let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return [:] }
    return object
}

private let generateAnswer = #"{"response":"{\"ok\":true}","done":true}"#

private func sampleRequest() -> LocalModelRequest {
    LocalModelRequest(
        model: "test-model", prompt: "Say ok.", schema: Data(#"{"type":"object"}"#.utf8),
        think: "low", contextLength: 4096, temperature: 0
    )
}

/// `LocalModelClient` with a fake transport: host choice, errors, the request body and the timeouts.
func localModelClientChecks() async throws -> [Outcome] {
    var outcomes = [Outcome]()

    let both = OllamaFake(answer: ollamaAnswer(devlabUp: true, macUp: true) { (200, generateAnswer) })
    let devlab = try await LocalModelClient(transport: both).generate(sampleRequest())
    outcomes.append(expectEqual("local model client: devlab answering is used", devlab.host, .devlab))
    outcomes.append(expectEqual("local model client: the model's json text is returned",
                                devlab.json, #"{"ok":true}"#))
    outcomes.append(expect("local model client: the Mac is never contacted while devlab answers",
                           !both.requests.contains { $0.url?.host == "localhost" }))
    outcomes.append(expectEqual("local model client: the probe waits 3 seconds",
                                both.requests.first?.timeoutInterval, 3))
    outcomes.append(expectEqual("local model client: generation waits 120 seconds",
                                both.generateRequests.first?.timeoutInterval, 120))

    let macOnly = OllamaFake(answer: ollamaAnswer(devlabUp: false, macUp: true) { (200, generateAnswer) })
    let mac = try await LocalModelClient(transport: macOnly).generate(sampleRequest())
    outcomes.append(expectEqual("local model client: the Mac answers when devlab is silent", mac.host, .mac))
    outcomes.append(expectEqual("local model client: the Mac generation goes to the Mac",
                                macOnly.generateRequests.first?.url?.host, "localhost"))

    let neither = OllamaFake(answer: ollamaAnswer(devlabUp: false, macUp: false) { (200, generateAnswer) })
    let none = await thrownError { try await LocalModelClient(transport: neither).generate(sampleRequest()) }
    outcomes.append(expectEqual("local model client: neither answering is noModelAvailable",
                                none as? LocalModelError, .noModelAvailable))
    outcomes.append(expectEqual("local model client: nothing is generated when neither answers",
                                neither.generateRequests.count, 0))

    let missing = OllamaFake(answer: ollamaAnswer(devlabUp: true, macUp: true) {
        (404, #"{"error":"model \"gpt-oss:20b\" not found, try pulling it first"}"#)
    })
    let missingError = await thrownError { try await LocalModelClient(transport: missing).generate(sampleRequest()) }
    outcomes.append(expectEqual("local model client: a missing model is modelMissing on the host",
                                missingError as? LocalModelError,
                                .modelMissing(host: .devlab, model: "test-model")))

    let broken = OllamaFake(answer: ollamaAnswer(devlabUp: true, macUp: true) { (500, "boom") })
    let brokenError = await thrownError { try await LocalModelClient(transport: broken).generate(sampleRequest()) }
    outcomes.append(expectEqual("local model client: a 500 is requestFailed with a short detail",
                                brokenError as? LocalModelError,
                                .requestFailed(host: .devlab, detail: "HTTP 500")))

    let devlabObject = sentObject(both.generateRequests.first)
    let macObject = sentObject(macOnly.generateRequests.first)
    outcomes.append(expect("local model client: keep_alive is absent for devlab",
                           devlabObject["keep_alive"] == nil))
    outcomes.append(expectEqual("local model client: keep_alive is 30s for the Mac",
                                macObject["keep_alive"] as? String, "30s"))
    outcomes.append(expectEqual("local model client: the body names the model",
                                devlabObject["model"] as? String, "test-model"))
    outcomes.append(expectEqual("local model client: the body asks for no stream",
                                devlabObject["stream"] as? Bool, false))
    outcomes.append(expectEqual("local model client: the body carries think",
                                devlabObject["think"] as? String, "low"))
    let options = devlabObject["options"] as? [String: Any]
    outcomes.append(expectEqual("local model client: the body carries the context length",
                                options?["num_ctx"] as? Int, 4096))
    outcomes.append(expectEqual("local model client: the body carries the temperature",
                                options?["temperature"] as? Double, 0))
    outcomes.append(expectEqual("local model client: the body carries the schema as format",
                                (devlabObject["format"] as? [String: Any])?["type"] as? String, "object"))
    return outcomes
}
