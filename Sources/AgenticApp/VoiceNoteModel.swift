import AgenticCore
import Foundation
import Observation

/// Where a voice note is: one phase for a spoken and a typed capture. `idle`, `typing`, `filing`, `preview`,
/// `correcting` and `revising` are owned here; `preparing` and `recording` mirror `SpeechRecorder`, and `failed`
/// is its failure. A correction is spoken in `correcting` and revised in `revising`.
enum VoiceNotePhase: Equatable {
    case idle
    case preparing
    case recording
    case typing
    case filing
    case preview
    case correcting
    case revising
    case failed(String)
}

/// The draft shown in the preview: what the filing model proposed, and what the owner changed.
struct VoiceNoteDraft: Equatable {
    let transcript: String
    var repoID: String?
    var target: VoiceFilingTarget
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
    /// The notes file the line went into, by its name.
    let fileName: String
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
    /// Why the last correction did not apply, nil otherwise. The draft stays in preview, as it was.
    private(set) var correctionProblem: String?
    /// Set when Control-Option-Command-N could not be registered at launch.
    var hotKeyUnavailable = false
    /// Set when Control-Option-Command-T could not be registered at launch.
    var typeHotKeyUnavailable = false

    /// The phases this model owns. Recording phases come from the recorder, except while a correction records.
    private var owned: VoiceNotePhase = .idle
    /// The repos read for the current preview. Empty outside a preview.
    private var catalog: [VoiceFilingRepo] = []
    /// The day title taken when the capture started filing; a correction reuses it.
    private var filingDay = ""
    private var isSaving = false
    /// Counts each capture, each correction and each cancel, so a late result for an older one is dropped.
    private var captureID = 0
    /// Hides `lastSaved` after its confirmation time; replaced by each save and cancelled by a new capture.
    private var confirmationTask: Task<Void, Never>?

    private let repos: ReposModel
    private let notes: NotesModel
    private let daily: DailyModel
    private let recorder: SpeechRecorder
    private let filer: VoiceFiler

    /// How long the save confirmation stays in the panel.
    static let confirmationSeconds: Double = 2

    init(repos: ReposModel, notes: NotesModel, daily: DailyModel, recorder: SpeechRecorder, filer: VoiceFiler) {
        self.repos = repos
        self.notes = notes
        self.daily = daily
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

    /// The files a note can go into in a repo of the current preview's catalog: its notes files, the Daily
    /// file when the catalog has one (for every repo), then a new note.
    func files(ofRepo repoID: String) -> [VoiceFilingTarget] {
        let notesFiles = (catalogRepo(repoID)?.files.map(\.target) ?? []).filter { $0 != .daily }
        let daily: [VoiceFilingTarget] = dailyOwner == nil ? [] : [.daily]
        return notesFiles + daily + [.newNote]
    }

    /// The sections of a file of a repo in the current preview's catalog; empty when there is none.
    /// The Daily file's sections are those of the repo that owns it.
    func sections(ofRepo repoID: String, target: VoiceFilingTarget) -> [String] {
        sectionRepo(for: target, repoID: repoID)?.sectionNames(of: target) ?? []
    }

    // MARK: - Intents

    /// Starts a spoken capture from idle or failed; stops and files the recording while recording. From the
    /// preview it starts a spoken correction, and stops and revises it while correcting. A correction still
    /// preparing ignores it: Cancel ends it. Ignored in the other phases, so a stray press loses nothing.
    func toggle() {
        switch phase {
        case .idle, .failed:
            beginCapture()
            Task { await recorder.start() }
        case .recording:
            endRecording()
        case .preview:
            beginCorrection()
        case .correcting:
            if recorder.state == .recording { endCorrectionRecording() }
        case .preparing, .typing, .filing, .revising:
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
        case .preparing, .recording, .typing, .filing, .preview, .correcting, .revising:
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

    /// Sends a typed correction of the preview's draft to the model. Blank text does nothing.
    func submitCorrection(_ text: String) {
        guard owned == .preview, draft != nil else { return }
        let instruction = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !instruction.isEmpty else { return }
        captureID += 1
        correctionProblem = nil
        owned = .revising
        revise(instruction, capture: captureID)
    }

    /// Ends a correction from `correcting` or `revising`. The draft stays as it was; a late result is dropped.
    func cancelCorrection() {
        guard owned == .correcting || owned == .revising else { return }
        captureID += 1
        recorder.cancel()
        correctionProblem = nil
        owned = .preview
    }

    func setTarget(_ target: VoiceFilingTarget) {
        guard owned == .preview else { return }
        draft?.target = target
        recomputeIsNewSection()
    }

    /// Changes the repo. The file moves to the new repo's first file unless the repo has the same one.
    func setRepo(_ repoID: String?) {
        guard owned == .preview else { return }
        draft?.repoID = repoID
        let targets = files(ofRepo: repoID ?? "")
        if let current = draft?.target, !targets.contains(current) {
            draft?.target = targets.first ?? .newNote
        }
        recomputeIsNewSection()
    }

    func setSection(_ section: String) {
        guard owned == .preview else { return }
        draft?.section = section
        recomputeIsNewSection()
    }

    func setLine(_ line: String) {
        guard owned == .preview else { return }
        draft?.line = line
    }

    /// Saves the draft's line into the chosen repo. Both open editors are saved first.
    func save() {
        guard !isSaving, owned == .preview, let current = draft else { return }
        // The Daily file is written at the root of the repo that owns it, whatever repo was chosen.
        let store = current.target == .daily
            ? DailyLocation.agenticRepo(in: availableRepos)
            : availableRepos.first { $0.id == current.repoID }
        guard let repo = store else {
            saveError = Strings.voiceNoteChooseRepo
            return
        }
        guard !current.line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            saveError = Strings.voiceNoteEmptyLine
            return
        }
        let notesSaved = notes.flushPendingSave()
        let dailySaved = daily.flush()
        guard notesSaved, dailySaved else {
            saveError = Strings.voiceNoteEditorUnsaved
            return
        }
        isSaving = true
        saveError = nil
        let capture = captureID
        let root = URL(fileURLWithPath: repo.path, isDirectory: true)
        Task {
            let result = await Task.detached {
                VoiceNoteModel.saveOffMain(line: current.line, section: current.section, target: current.target, root: root)
            }.value
            finishSave(result, repoName: repo.name, section: current.section, capture: capture)
        }
    }

    /// Ends whatever is open, including a recording, a correction or a filing in flight. Their results are dropped.
    func cancel() {
        captureID += 1
        recorder.cancel()
        owned = .idle
        draft = nil
        catalog = []
        typedText = ""
        filingText = ""
        saveError = nil
        correctionProblem = nil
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
        filingDay = VoiceFilingPrompt.dayTitle(for: Date())
        let available = availableRepos
        let dailyRepoID = DailyLocation.agenticRepo(in: repos.repos)?.id
        let day = filingDay
        let filer = self.filer
        Task {
            let outcome = await Task.detached {
                await VoiceNoteModel.fileOffMain(
                    transcript: transcript, repos: available, dailyRepoID: dailyRepoID, today: day, filer: filer
                )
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
            target: proposal.target,
            section: proposal.section,
            isNewSection: proposal.isNewSection,
            line: proposal.line,
            host: outcome.host,
            filingProblem: outcome.problem
        )
        filingText = ""
        owned = .preview
    }

    // MARK: - Corrections

    /// From the preview: the recorder starts for a spoken correction, and the phase is `correcting`.
    private func beginCorrection() {
        captureID += 1
        correctionProblem = nil
        owned = .correcting
        let capture = captureID
        Task {
            await recorder.start()
            finishCorrectionStart(capture: capture)
        }
    }

    /// A correction that could not start (permission, model install) returns to the preview with the reason.
    private func finishCorrectionStart(capture: Int) {
        guard capture == captureID, owned == .correcting else { return }
        guard case .failed(let failure) = recorder.state else { return }
        recorder.cancel()
        correctionProblem = VoiceNoteMessages.recording(failure)
        owned = .preview
    }

    private func endCorrectionRecording() {
        owned = .revising
        let capture = captureID
        Task {
            let transcript = await recorder.stop()
            finishCorrectionRecording(transcript, capture: capture)
        }
    }

    /// An empty transcript leaves the draft as it was.
    private func finishCorrectionRecording(_ transcript: String, capture: Int) {
        guard capture == captureID, owned == .revising else { return }
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            owned = .preview
            return
        }
        revise(text, capture: capture)
    }

    /// Asks the filer to revise the draft, off the main actor. The catalog is read again there too.
    private func revise(_ instruction: String, capture: Int) {
        guard let current = draft else { return }
        let proposal = VoiceFilingProposal(
            repoID: current.repoID, section: current.section, isNewSection: current.isNewSection,
            line: current.line, target: current.target
        )
        let available = availableRepos
        let dailyRepoID = DailyLocation.agenticRepo(in: repos.repos)?.id
        let day = filingDay
        let filer = self.filer
        Task {
            let result = await Task.detached {
                await VoiceNoteModel.reviseOffMain(
                    proposal, instruction: instruction, repos: available, dailyRepoID: dailyRepoID,
                    today: day, filer: filer
                )
            }.value
            finishRevision(result, capture: capture)
        }
    }

    /// The revised fields and host replace the draft; the transcript stays. A failure keeps the draft.
    private func finishRevision(_ result: Result<RevisionOutcome, Error>, capture: Int) {
        guard capture == captureID, owned == .revising, let current = draft else { return }
        owned = .preview
        switch result {
        case .success(let outcome):
            catalog = outcome.catalog
            let revised = outcome.proposal
            draft = VoiceNoteDraft(
                transcript: current.transcript,
                repoID: revised.repoID,
                target: revised.target,
                section: revised.section,
                isNewSection: revised.isNewSection,
                line: revised.line,
                host: outcome.host,
                filingProblem: nil
            )
        case .failure(let error):
            correctionProblem = VoiceNoteMessages.correctionProblem(for: error)
        }
    }

    private func finishSave(_ result: Result<String, Error>, repoName: String, section: String, capture: Int) {
        isSaving = false
        guard capture == captureID, owned == .preview else { return }
        switch result {
        case .success(let fileName):
            lastSaved = VoiceNoteSaved(repoName: repoName, section: section, fileName: fileName)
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

    private func catalogRepo(_ repoID: String?) -> VoiceFilingRepo? {
        catalog.first { $0.id == repoID }
    }

    /// The repo of the catalog that owns the Daily file, nil when there is none.
    private var dailyOwner: VoiceFilingRepo? {
        catalog.first { repo in repo.files.contains { $0.target == .daily } }
    }

    /// The catalog repo whose file `target` is: the Daily owner for `.daily`, else the chosen repo.
    private func sectionRepo(for target: VoiceFilingTarget, repoID: String?) -> VoiceFilingRepo? {
        target == .daily ? dailyOwner : catalogRepo(repoID)
    }

    /// A new note has no section yet; a section of a file is new when the catalog does not name it.
    private func recomputeIsNewSection() {
        guard let current = draft else { return }
        if current.target == .newNote {
            draft?.isNewSection = true
            return
        }
        let owner = sectionRepo(for: current.target, repoID: current.repoID)
        let known = owner?.exists(section: current.section, in: current.target) ?? false
        draft?.isNewSection = !known
    }
}
