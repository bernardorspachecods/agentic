import Foundation

public struct VoiceFiler: Sendable {
    public static let entry = "filing"
    private static let contextLength = 4096

    let client: LocalModelClient

    public init(client: LocalModelClient) {
        self.client = client
    }

    public func file(transcript: String, repos: [VoiceFilingRepo], today: String) async throws
        -> (VoiceFilingProposal, source: LocalModelSource) {
        try await answer(to: VoiceFilingPrompt.text(transcript: transcript, repos: repos, today: today), repos: repos)
    }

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
