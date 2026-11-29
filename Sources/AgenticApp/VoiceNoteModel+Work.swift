import AgenticCore
import Foundation

/// The work of a voice note that runs off the main actor: the filing, the correction and the save. These
/// take only Sendable values and touch no state of the model; the model applies their results.
@MainActor
extension VoiceNoteModel {
    /// What the filing returns: the proposal, the catalog it was built from and the host, or the fallback
    /// with the reason when no model answered. Carries the transcript so the preview keeps it.
    struct FilingOutcome: Sendable {
        let transcript: String
        let proposal: VoiceFilingProposal
        let catalog: [VoiceFilingRepo]
        let host: LocalModelHost?
        let problem: String?
    }

    /// What a correction returns: the revised proposal, the host that answered and the catalog it was built from.
    struct RevisionOutcome: Sendable {
        let proposal: VoiceFilingProposal
        let host: LocalModelHost
        let catalog: [VoiceFilingRepo]
    }

    /// The catalog of every repo. Only the repo `dailyRepoID` names includes its Daily file.
    nonisolated static func catalogOffMain(_ repos: [Repo], dailyRepoID: String?) -> [VoiceFilingRepo] {
        repos.map { VoiceFilingCatalog.repo(for: $0, includesDaily: $0.id == dailyRepoID) }
    }

    /// Builds the catalog for every repo and asks the filer. A failed filing still yields a proposal:
    /// the transcript as one line in the inbox, so nothing spoken is lost.
    nonisolated static func fileOffMain(
        transcript: String, repos: [Repo], dailyRepoID: String?, today: String, filer: VoiceFiler
    ) async -> FilingOutcome {
        let catalog = catalogOffMain(repos, dailyRepoID: dailyRepoID)
        do {
            let (proposal, host) = try await filer.file(transcript: transcript, repos: catalog, today: today)
            return FilingOutcome(transcript: transcript, proposal: proposal, catalog: catalog, host: host, problem: nil)
        } catch {
            return FilingOutcome(
                transcript: transcript,
                proposal: .fallback(transcript: transcript),
                catalog: catalog,
                host: nil,
                problem: VoiceNoteMessages.filingProblem(for: error)
            )
        }
    }

    /// Reads the catalog again and asks the filer to revise the proposal with `instruction`.
    nonisolated static func reviseOffMain(
        _ proposal: VoiceFilingProposal, instruction: String, repos: [Repo], dailyRepoID: String?,
        today: String, filer: VoiceFiler
    ) async -> Result<RevisionOutcome, Error> {
        let catalog = catalogOffMain(repos, dailyRepoID: dailyRepoID)
        do {
            let (revised, host) = try await filer.revise(proposal, instruction: instruction, repos: catalog, today: today)
            return .success(RevisionOutcome(proposal: revised, host: host, catalog: catalog))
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
