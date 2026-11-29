import AgenticCore
import Foundation
import Observation

/// Where a voice note is: one phase for a spoken and a typed capture. `idle`, `typing`, `filing` and
/// `preview` are owned here; `preparing` and `recording` mirror `SpeechRecorder`, and `failed` is its failure.
enum VoiceNotePhase: Equatable {
    case idle
    case preparing
    case recording
    case typing
    case filing
    case preview
    case failed(String)
}

/// The draft shown in the preview: what the filing model proposed, and what the owner changed.
struct VoiceNoteDraft: Equatable {
    let transcript: String
    var repoID: String?
    var section: String
    var isNewSection: Bool
    var line: String
    /// The host that answered, nil when no model answered.
    let host: LocalModelHost?
    /// Why the note was not filed by a model, nil when it was.
    let filingProblem: String?
}

/// The last note filed, for the window to confirm.
struct VoiceNoteSaved: Equatable {
    let repoName: String
    let section: String
}

/// Runs one voice note from start to save, spoken or typed. Both kinds end in the same filing, preview
/// and save. Views send intents here and render what this model publishes; the file reads, the model
/// call and the save run off the main actor and their results come back here.
@MainActor
@Observable
final class VoiceNoteModel {
    /// The owner's typed text while a typed capture is open.
    private(set) var typedText = ""
    /// The draft of the capture in preview; nil otherwise.
    private(set) var draft: VoiceNoteDraft?
    /// The text being filed: the transcript of a spoken note or the typed text. Empty outside filing.
    private(set) var filingText = ""
    /// The last successful save. Cleared two seconds after the save, by `confirmationTask`.
    private(set) var lastSaved: VoiceNoteSaved?
    /// Why the last save failed, nil otherwise. The draft stays in preview.
    private(set) var saveError: String?
    /// Set when Control-Option-Command-N could not be registered at launch.
    var hotKeyUnavailable = false
    /// Set when Control-Option-Command-T could not be registered at launch.
    var typeHotKeyUnavailable = false

    /// The phases this model owns: idle, typing, filing and preview. Recording phases come from the recorder.
    private var owned: VoiceNotePhase = .idle
    /// The repos read for the current preview. Empty outside a preview.
    private var catalog: [VoiceFilingRepo] = []
    private var isSaving = false
    /// Counts each capture and each cancel, so a late result for an older capture is dropped.
    private var captureID = 0
    /// Hides `lastSaved` after its confirmation time; replaced by each save and cancelled by a new capture.
    private var confirmationTask: Task<Void, Never>?

    private let repos: ReposModel
    private let notes: NotesModel
    private let recorder: SpeechRecorder
    private let filer: VoiceFiler

    /// How long the save confirmation stays in the panel.
    static let confirmationSeconds: Double = 2

    init(repos: ReposModel, notes: NotesModel, recorder: SpeechRecorder, filer: VoiceFiler) {
        self.repos = repos
        self.notes = notes
        self.recorder = recorder
        self.filer = filer
    }

    /// The current phase. The recorder's state shows while no phase of this model is open.
    var phase: VoiceNotePhase {
        if owned != .idle { return owned }
        switch recorder.state {
        case .idle: return .idle
        case .preparing: return .preparing
        case .recording: return .recording
        case .failed(let failure): return .failed(VoiceNoteMessages.recording(failure))
        }
    }

    /// The live text of the spoken capture.
    var recorderTranscript: String { recorder.transcript }

    /// The repos whose folder exists now, in `Repo.sorted` order.
    var availableRepos: [Repo] {
        Repo.sorted(repos.repos.filter(\.isAvailable))
    }

    /// The sections of a repo in the current preview's catalog; empty when there is none.
    func sections(ofRepo repoID: String) -> [String] {
        catalog.first { $0.id == repoID }?.sectionNames(of: .note("notes")) ?? []
    }

    // MARK: - Intents

    /// Starts a spoken capture from idle or failed; stops and files the recording while recording.
    /// Ignored in the other phases, so a stray press never loses a capture or a draft.
    func toggle() {
        switch phase {
        case .idle, .failed:
            beginCapture()
            Task { await recorder.start() }
        case .recording:
            endRecording()
        case .preparing, .typing, .filing, .preview:
            return
        }
    }

    /// Opens a typed capture from idle or failed. Ignored in every other phase.
    func startTyping() {
        switch phase {
        case .idle, .failed:
            beginCapture()
            recorder.cancel()
            typedText = ""
            owned = .typing
        case .preparing, .recording, .typing, .filing, .preview:
            return
        }
    }

    func setTypedText(_ text: String) {
        guard owned == .typing else { return }
        typedText = text
    }

    /// Files the typed text. Blank text goes back to idle.
    func submitTyped() {
        guard owned == .typing else { return }
        let text = typedText.trimmingCharacters(in: .whitespacesAndNewlines)
        typedText = ""
        guard !text.isEmpty else {
            owned = .idle
            return
        }
        owned = .filing
        file(text, capture: captureID)
    }

    func setRepo(_ repoID: String?) {
        guard draft != nil else { return }
        draft?.repoID = repoID
        recomputeIsNewSection()
    }

    func setSection(_ section: String) {
        guard draft != nil else { return }
        draft?.section = section
        recomputeIsNewSection()
    }

    func setLine(_ line: String) {
        guard draft != nil else { return }
        draft?.line = line
    }

    /// Saves the draft's line into the chosen repo. The open editor is saved first.
    func save() {
        guard !isSaving, owned == .preview, let current = draft else { return }
        guard let repo = availableRepos.first(where: { $0.id == current.repoID }) else {
            saveError = Strings.voiceNoteChooseRepo
            return
        }
        guard !current.line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            saveError = Strings.voiceNoteEmptyLine
            return
        }
        guard notes.flushPendingSave() else {
            saveError = Strings.voiceNoteEditorUnsaved
            return
        }
        isSaving = true
        saveError = nil
        let capture = captureID
        let root = URL(fileURLWithPath: repo.path, isDirectory: true)
        Task {
            let result = await Task.detached {
                VoiceNoteModel.saveOffMain(line: current.line, section: current.section, root: root)
            }.value
            finishSave(result, repoName: repo.name, section: current.section, capture: capture)
        }
    }

    /// Ends whatever is open, including a recording or a filing in flight. Its results are dropped.
    func cancel() {
        captureID += 1
        recorder.cancel()
        owned = .idle
        draft = nil
        catalog = []
        typedText = ""
        filingText = ""
        saveError = nil
    }

    /// A new capture starts: the previous confirmation goes, and the capture counter moves on.
    private func beginCapture() {
        captureID += 1
        confirmationTask?.cancel()
        lastSaved = nil
    }

    // MARK: - Stop and filing

    private func endRecording() {
        owned = .filing
        let capture = captureID
        Task {
            let transcript = await recorder.stop()
            finishRecording(transcript, capture: capture)
        }
    }

    private func finishRecording(_ transcript: String, capture: Int) {
        guard capture == captureID, owned == .filing else { return }
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            owned = .idle
            return
        }
        file(text, capture: capture)
    }

    /// Reads the catalog and asks the filer, both off the main actor. The result comes back to `receive`.
    private func file(_ transcript: String, capture: Int) {
        filingText = transcript
        let repos = availableRepos
        let filer = self.filer
        Task {
            let outcome = await Task.detached {
                await VoiceNoteModel.fileOffMain(transcript: transcript, repos: repos, filer: filer)
            }.value
            receive(outcome, capture: capture)
        }
    }

    private func receive(_ outcome: FilingOutcome, capture: Int) {
        guard capture == captureID, owned == .filing else { return }
        catalog = outcome.catalog
        let proposal = outcome.proposal
        draft = VoiceNoteDraft(
            transcript: outcome.transcript,
            repoID: proposal.repoID,
            section: proposal.section,
            isNewSection: proposal.isNewSection,
            line: proposal.line,
            host: outcome.host,
            filingProblem: outcome.problem
        )
        filingText = ""
        owned = .preview
    }

    private func finishSave(_ result: Result<Void, Error>, repoName: String, section: String, capture: Int) {
        isSaving = false
        guard capture == captureID, owned == .preview else { return }
        switch result {
        case .success:
            lastSaved = VoiceNoteSaved(repoName: repoName, section: section)
            showConfirmation()
            draft = nil
            catalog = []
            saveError = nil
            owned = .idle
        case .failure(let error):
            saveError = VoiceNoteMessages.saveProblem(for: error)
        }
    }

    /// Clears `lastSaved` after `confirmationSeconds`, unless a new capture has cleared it already.
    private func showConfirmation() {
        confirmationTask?.cancel()
        confirmationTask = Task {
            try? await Task.sleep(for: .seconds(Self.confirmationSeconds))
            guard !Task.isCancelled else { return }
            lastSaved = nil
        }
    }

    private func recomputeIsNewSection() {
        guard let current = draft else { return }
        let known = sections(ofRepo: current.repoID ?? "")
        draft?.isNewSection = !known.contains { $0.caseInsensitiveCompare(current.section) == .orderedSame }
    }

    // MARK: - Work off the main actor

    /// What the filing returns: the proposal, the catalog it was built from and the host, or the fallback
    /// with the reason when no model answered. Carries the transcript so the preview keeps it.
    struct FilingOutcome: Sendable {
        let transcript: String
        let proposal: VoiceFilingProposal
        let catalog: [VoiceFilingRepo]
        let host: LocalModelHost?
        let problem: String?
    }

    /// Builds the catalog for every repo and asks the filer. A failed filing still yields a proposal:
    /// the transcript as one line in the inbox, so nothing spoken is lost.
    nonisolated static func fileOffMain(transcript: String, repos: [Repo], filer: VoiceFiler) async -> FilingOutcome {
        let catalog = repos.map { VoiceFilingCatalog.repo(for: $0, includesDaily: false) }
        do {
            let (proposal, host) = try await filer.file(
                transcript: transcript, repos: catalog, today: VoiceFilingPrompt.dayTitle(for: Date())
            )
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

    nonisolated static func saveOffMain(line: String, section: String, root: URL) -> Result<Void, Error> {
        Result { _ = try VoiceNoteSaver.save(line: line, section: section, target: .note("notes"), toRepoAt: root) }
    }
}
