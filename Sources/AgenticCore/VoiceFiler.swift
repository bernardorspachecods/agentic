import Foundation

/// The voice note use of the local model: asks for a filing proposal for a spoken idea, or for a revision
/// of one, and reads the answer with `VoiceFilingPrompt`. Network failures are the client's `LocalModelError`.
public struct VoiceFiler: Sendable {
    /// The model that files voice notes. The client does not name it.
    private static let model = "gpt-oss:20b"
    private static let contextLength = 4096

    let client: LocalModelClient

    public init(client: LocalModelClient = LocalModelClient()) {
        self.client = client
    }

    /// The proposal for `transcript` and the host that answered it. `today` is the day title (`VoiceFilingPrompt.dayTitle`).
    public func file(transcript: String, repos: [VoiceFilingRepo], today: String) async throws
        -> (VoiceFilingProposal, host: LocalModelHost) {
        try await answer(to: VoiceFilingPrompt.text(transcript: transcript, repos: repos, today: today), repos: repos)
    }

    /// The proposal with `instruction` (spoken or typed) applied to `proposal`, and the host that answered it.
    public func revise(
        _ proposal: VoiceFilingProposal, instruction: String, repos: [VoiceFilingRepo], today: String
    ) async throws -> (VoiceFilingProposal, host: LocalModelHost) {
        let prompt = VoiceFilingPrompt.revisionText(
            proposal: proposal, instruction: instruction, repos: repos, today: today
        )
        return try await answer(to: prompt, repos: repos)
    }

    private func answer(to prompt: String, repos: [VoiceFilingRepo]) async throws
        -> (VoiceFilingProposal, host: LocalModelHost) {
        let schema = try JSONSerialization.data(withJSONObject: VoiceFilingPrompt.schema(for: repos))
        let request = LocalModelRequest(
            model: Self.model,
            prompt: prompt,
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
