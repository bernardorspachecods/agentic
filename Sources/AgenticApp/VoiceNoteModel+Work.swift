import AgenticCore
import Foundation

@MainActor
extension VoiceNoteModel {
    struct FilingOutcome: Sendable {
        let transcript: String
        let proposal: VoiceFilingProposal
        let catalog: [VoiceFilingRepo]
        let source: LocalModelSource?
        let problem: String?
    }

    struct RevisionOutcome: Sendable {
        let proposal: VoiceFilingProposal
        let source: LocalModelSource
        let catalog: [VoiceFilingRepo]
    }

    nonisolated static func catalogOffMain(_ repos: [Repo], dailyRepoID: String?) -> [VoiceFilingRepo] {
        repos.map { VoiceFilingCatalog.repo(for: $0, includesDaily: $0.id == dailyRepoID) }
    }

    @concurrent nonisolated static func fileOffMain(
        transcript: String, repos: [Repo], dailyRepoID: String?, today: String, filer: VoiceFiler
    ) async -> FilingOutcome {
        let catalog = catalogOffMain(repos, dailyRepoID: dailyRepoID)
        do {
            let (proposal, source) = try await filer.file(transcript: transcript, repos: catalog, today: today)
            return FilingOutcome(transcript: transcript, proposal: proposal, catalog: catalog, source: source, problem: nil)
        } catch {
            return FilingOutcome(
                transcript: transcript,
                proposal: .fallback(transcript: transcript),
                catalog: catalog,
                source: nil,
                problem: VoiceNoteMessages.filingProblem(for: error)
            )
        }
    }

    @concurrent nonisolated static func reviseOffMain(
        _ proposal: VoiceFilingProposal, instruction: String, repos: [Repo], dailyRepoID: String?,
        today: String, filer: VoiceFiler
    ) async -> Result<RevisionOutcome, Error> {
        let catalog = catalogOffMain(repos, dailyRepoID: dailyRepoID)
        do {
            let (revised, source) = try await filer.revise(proposal, instruction: instruction, repos: catalog, today: today)
            return .success(RevisionOutcome(proposal: revised, source: source, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    nonisolated static func saveOffMain(
        line: String, section: String, target: VoiceFilingTarget, root: URL
    ) -> Result<String, Error> {
        Result { try VoiceNoteSaver.save(line: line, section: section, target: target, toRepoAt: root) }
    }
}
