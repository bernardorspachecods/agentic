import Foundation

/// The voice note use of the local model: asks for a filing proposal for a spoken idea and reads the
/// answer with `VoiceFilingPrompt`. Network failures are the client's `LocalModelError`.
public struct VoiceFiler: Sendable {
    /// The model that files voice notes. The client does not name it.
    private static let model = "gpt-oss:20b"
    private static let contextLength = 4096

    let client: LocalModelClient

    public init(client: LocalModelClient = LocalModelClient()) {
        self.client = client
    }

    /// The proposal for `transcript` and the host that answered it.
    public func file(transcript: String, repos: [VoiceFilingRepo]) async throws -> (VoiceFilingProposal, host: LocalModelHost) {
        let schema = try JSONSerialization.data(withJSONObject: VoiceFilingPrompt.schema(for: repos))
        let request = LocalModelRequest(
            model: Self.model,
            prompt: VoiceFilingPrompt.text(transcript: transcript, repos: repos),
            schema: schema,
            think: "low",
            contextLength: Self.contextLength,
            temperature: 0
        )
        let answer = try await client.generate(request)
        let proposal = try VoiceFilingPrompt.proposal(fromModelJSON: answer.json, repos: repos)
        return (proposal, answer.host)
    }
}
