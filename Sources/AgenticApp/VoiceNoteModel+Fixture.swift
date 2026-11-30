#if DEBUG
import AgenticCore
import Foundation

/// One panel state drawn by `VoiceNoteRender`: its PNG name, its model, and the text typed into its field, which
/// the field holds itself rather than the model.
struct VoiceNoteRenderCase {
    let name: String
    let model: VoiceNoteModel
    var typedText = ""
}

/// The fixtures `VoiceNoteRender` draws: one model per panel state, with fixed text and a temporary folder for
/// the repo list. No recorder starts, nothing is filed or saved, and the owner's repos, notes and Daily are never read.
@MainActor
enum VoiceNoteRenderFixtures {
    /// The repos of the fixture: two temporary folders, `homelab` with notes and `agentic` with the Daily file.
    static func repos(in root: URL) throws -> ReposModel {
        try? FileManager.default.removeItem(at: root)
        for name in fixtureRepoNames {
            try FileManager.default.createDirectory(
                at: root.appendingPathComponent(name, isDirectory: true), withIntermediateDirectories: true
            )
        }
        let repos = ReposModel(store: RepoStore(file: root.appendingPathComponent("repos.json")), client: BkfClient())
        for name in fixtureRepoNames {
            repos.add(folder: root.appendingPathComponent(name, isDirectory: true))
        }
        return repos
    }

    private static let fixtureRepoNames = ["homelab", "agentic"]

    /// Every state the panel can show, by the name of its PNG files, in the order they are drawn.
    static func cases(repos: ReposModel) -> [VoiceNoteRenderCase] {
        let homelab = repoID("homelab", in: repos)
        let agentic = repoID("agentic", in: repos)
        let catalog = fixtureCatalog(homelab: homelab, agentic: agentic)
        let transcript = "Check the devlab backup job on Friday"
        let source = LocalModelSource(host: "devlab", model: "gpt-oss:20b", isFallback: false)
        let proposal = VoiceNoteDraft(
            transcript: transcript, repoID: homelab, target: .note("notes"), section: "Devlab",
            isNewSection: false, line: "- Check the devlab backup job on Friday", source: source, filingProblem: nil
        )
        let fallback = VoiceNoteDraft(
            transcript: transcript, repoID: nil, target: .newNote, section: "", isNewSection: true,
            line: "- Check the devlab backup job on Friday", source: nil,
            filingProblem: VoiceNoteMessages.filingProblem(for: LocalModelError.noModelAvailable)
        )
        let byFallback = VoiceNoteDraft(
            transcript: transcript, repoID: homelab, target: .note("notes"), section: "Devlab", isNewSection: false,
            line: "- Check the devlab backup job on Friday",
            source: LocalModelSource(host: "mac", model: "qwen3:8b", isFallback: true), filingProblem: nil
        )
        var daily = proposal
        daily.repoID = agentic
        daily.target = .daily
        daily.section = "Today"
        daily.isNewSection = false
        daily.line = "- Call the dentist"
        let saved = VoiceNoteSaved(repoName: "homelab", section: "Devlab", fileName: "notes.md")
        let dictationProblem = VoiceNoteMessages.recording(.microphoneDenied)

        return [
            VoiceNoteRenderCase(name: "idle-saved", model: model(repos, lastSaved: saved)),
            VoiceNoteRenderCase(name: "typing-empty", model: model(repos, owned: .typing)),
            VoiceNoteRenderCase(name: "typing-text", model: model(repos, owned: .typing), typedText: "Buy milk"),
            VoiceNoteRenderCase(name: "typing-dictating", model: model(
                repos, owned: .typing, transcript: "Rotate the Tailscale key before the trip", dictating: true
            )),
            VoiceNoteRenderCase(name: "typing-dictation-problem", model: model(
                repos, owned: .typing, dictationProblem: dictationProblem
            )),
            VoiceNoteRenderCase(name: "filing", model: model(repos, owned: .filing, filing: transcript)),
            VoiceNoteRenderCase(name: "preview", model: model(repos, owned: .preview, draft: proposal)),
            VoiceNoteRenderCase(name: "preview-fallback", model: model(repos, owned: .preview, draft: fallback)),
            VoiceNoteRenderCase(name: "preview-fallback-model", model: model(repos, owned: .preview, draft: byFallback)),
            VoiceNoteRenderCase(name: "preview-daily", model: model(repos, owned: .preview, draft: daily)),
            VoiceNoteRenderCase(name: "preview-dictating", model: model(
                repos, owned: .preview, transcript: "Make it Friday", draft: proposal, dictating: true
            )),
            VoiceNoteRenderCase(name: "revising", model: model(repos, owned: .revising, draft: proposal)),
            VoiceNoteRenderCase(name: "preview-correction-problem", model: model(
                repos, owned: .preview, draft: proposal,
                correctionProblem: VoiceNoteMessages.correctionProblem(for: LocalModelError.noModelAvailable)
            )),
        ]
    }

    private static func fixtureCatalog(homelab: String, agentic: String) -> [VoiceFilingRepo] {
        [
            VoiceFilingRepo(id: homelab, name: "homelab", about: "Infrastructure notes", files: [
                VoiceFilingFile(target: .note("notes"), headings: [
                    VoiceFilingHeading(level: 2, text: "Devlab"), VoiceFilingHeading(level: 2, text: "Mac"),
                ]),
            ]),
            VoiceFilingRepo(id: agentic, name: "agentic", about: "The app", files: [
                VoiceFilingFile(target: .note("notes"), headings: [VoiceFilingHeading(level: 2, text: "Ideas")]),
                VoiceFilingFile(target: .daily, headings: [VoiceFilingHeading(level: 2, text: "Today")]),
            ]),
        ]
    }

    private static func repoID(_ name: String, in repos: ReposModel) -> String {
        repos.repos.first { $0.name == name }?.id ?? name
    }

    /// A model put in one state. Every model gets the same repos and catalog, so a draft's ids resolve.
    private static func model(
        _ repos: ReposModel,
        owned: VoiceNotePhase = .idle,
        transcript: String = "",
        filing: String = "",
        draft: VoiceNoteDraft? = nil,
        lastSaved: VoiceNoteSaved? = nil,
        correctionProblem: String? = nil,
        dictating: Bool = false,
        dictationProblem: String? = nil
    ) -> VoiceNoteModel {
        let daily = DailyModel(repos: { repos.repos })
        let notes = NotesModel(repos: { repos.repos }, daily: daily)
        let model = VoiceNoteModel(
            repos: repos, notes: notes, daily: daily, recorder: SpeechRecorder(), filer: .app
        )
        model.renderFixture(
            owned: owned, transcript: transcript, filingText: filing, draft: draft,
            catalog: fixtureCatalog(homelab: repoID("homelab", in: repos), agentic: repoID("agentic", in: repos)),
            lastSaved: lastSaved, correctionProblem: correctionProblem,
            isDictating: dictating, dictationProblem: dictationProblem
        )
        return model
    }
}
#endif
