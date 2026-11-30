import Foundation

/// The voice note use of the local model: asks for a filing proposal for a spoken idea, or for a revision
/// of one, and reads the answer with `VoiceFilingPrompt`. Failures to reach the model are the client's `LocalModelError`.
public struct VoiceFiler: Sendable {
    /// The entry of `homelab.toml` that names the machines and models that file voice notes.
    public static let entry = "filing"
    private static let contextLength = 4096

    let client: LocalModelClient

    public init(client: LocalModelClient) {
        self.client = client
    }

    /// The proposal for `transcript` and what answered it. `today` is the day title (`VoiceFilingPrompt.dayTitle`).
    public func file(transcript: String, repos: [VoiceFilingRepo], today: String) async throws
        -> (VoiceFilingProposal, source: LocalModelSource) {
        try await answer(to: VoiceFilingPrompt.text(transcript: transcript, repos: repos, today: today), repos: repos)
    }

    /// The proposal with `instruction` (spoken or typed) applied to `proposal`, and what answered it.
    public func revise(
        _ proposal: VoiceFilingProposal, instruction: String, repos: [VoiceFilingRepo], today: String
    ) async throws -> (VoiceFilingProposal, source: LocalModelSource) {
        let prompt = VoiceFilingPrompt.revisionText(
            proposal: proposal, instruction: instruction, repos: repos, today: today
        )
        return try await answer(to: prompt, repos: repos)
    }

    private func answer(to prompt: String, repos: [VoiceFilingRepo]) async throws
        -> (VoiceFilingProposal, source: LocalModelSource) {
        let schema = try JSONSerialization.data(withJSONObject: VoiceFilingPrompt.schema(for: repos))
        let request = LocalModelRequest(
            prompt: prompt,
            schema: schema,
            think: "low",
            contextLength: Self.contextLength,
            temperature: 0
        )
        let answer = try await client.generate(request)
        let proposal = try VoiceFilingPrompt.proposal(fromModelJSON: answer.json, repos: repos)
        return (proposal, answer.source)
    }
}
