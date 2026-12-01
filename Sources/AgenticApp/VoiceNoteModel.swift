import AgenticCore
import Foundation
import Observation

enum VoiceNotePhase: Equatable {
    case idle
    case typing
    case filing
    case preview
    case revising
}

struct VoiceNoteDraft: Equatable {
    let transcript: String
    var repoID: String?
    var target: VoiceFilingTarget
    var section: String
    var isNewSection: Bool
    var line: String
    let source: LocalModelSource?
    let filingProblem: String?
}

struct VoiceNoteSaved: Equatable {
    let repoName: String
    let section: String
    let fileName: String
}

@MainActor
@Observable
final class VoiceNoteModel {
    private(set) var draft: VoiceNoteDraft?
    private(set) var filingText = ""
    private(set) var lastSaved: VoiceNoteSaved?
    private(set) var saveError: String?
    private(set) var correctionProblem: String?
    private(set) var isDictating = false
    private(set) var dictationProblem: String?
    var hotKeyUnavailable = false

    private var owned: VoiceNotePhase = .idle
    private var catalog: [VoiceFilingRepo] = []
    private var filingDay = ""
    private var isSaving = false
    private var captureID = 0
    private var confirmationTask: Task<Void, Never>?
    private var dictationTask: Task<Void, Never>?
    private var dictationSession = 0

    private var requestTask: Task<Void, Never>?

    private let repos: ReposModel
    private let notes: NotesModel
    private let daily: DailyModel
    private let recorder: SpeechRecorder
    private let filer: VoiceFiler

    static let confirmationSeconds: Double = 2

    init(repos: ReposModel, notes: NotesModel, daily: DailyModel, recorder: SpeechRecorder, filer: VoiceFiler) {
        self.repos = repos
        self.notes = notes
        self.daily = daily
        self.recorder = recorder
        self.filer = filer
    }

    var phase: VoiceNotePhase { owned }

    var recorderTranscript: String { recorder.transcript }

    var availableRepos: [Repo] {
        Repo.sorted(repos.repos.filter(\.isAvailable))
    }

    func files(ofRepo repoID: String) -> [VoiceFilingTarget] {
        let notesFiles = (catalogRepo(repoID)?.files.map(\.target) ?? []).filter { $0 != .daily }
        let daily: [VoiceFilingTarget] = dailyOwner == nil ? [] : [.daily]
        return notesFiles + daily + [.newNote]
    }

    func sections(ofRepo repoID: String, target: VoiceFilingTarget) -> [String] {
        sectionRepo(for: target, repoID: repoID)?.sectionNames(of: target) ?? []
    }

#if DEBUG
    func renderFixture(
        owned phase: VoiceNotePhase, transcript: String, filingText filing: String,
        draft fixtureDraft: VoiceNoteDraft?, catalog fixtureCatalog: [VoiceFilingRepo],
        lastSaved saved: VoiceNoteSaved?, correctionProblem problem: String?,
        isDictating dictating: Bool, dictationProblem dictation: String?
    ) {
        owned = phase
        recorder.renderFixture(state: .idle, transcript: transcript)
        filingText = filing
        draft = fixtureDraft
        catalog = fixtureCatalog
        lastSaved = saved
        correctionProblem = problem
        isDictating = dictating
        dictationProblem = dictation
    }
#endif

    func openNote() {
        guard owned == .idle else { return }
        beginCapture()
        owned = .typing
        dictationProblem = nil
        let capture = captureID
        Task {
            guard let failure = await recorder.prepare(), capture == captureID else { return }
            dictationProblem = VoiceNoteMessages.recording(failure)
        }
    }

    func startDictation() {
        guard !isDictating, owned == .typing || owned == .preview else { return }
        dictationSession += 1
        let session = dictationSession
        isDictating = true
        dictationProblem = nil
        recorder.cancel()
        dictationTask = Task {
            guard session == dictationSession, !Task.isCancelled else { return }
            await recorder.start()
            if case .failed(let failure) = recorder.state, session == dictationSession {
                dictationProblem = VoiceNoteMessages.recording(failure)
                isDictating = false
            }
        }
    }

    func endDictation() {
        guard isDictating else { return }
        let session = dictationSession
        let starting = dictationTask
        dictationTask = Task {
            await starting?.value
            _ = await recorder.stop()
            if session == dictationSession {
                isDictating = false
            }
        }
    }

    func cancelDictation() {
        guard isDictating else { return }
        dictationSession += 1
        dictationTask?.cancel()
        dictationTask = nil
        recorder.cancel()
        isDictating = false
    }

    func submitTyped(_ text: String) {
        guard owned == .typing, !isDictating else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            owned = .idle
            return
        }
        owned = .filing
        file(trimmed, capture: captureID)
    }

    func submitCorrection(_ text: String) {
        guard owned == .preview, draft != nil else { return }
        let instruction = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !instruction.isEmpty else { return }
        captureID += 1
        correctionProblem = nil
        owned = .revising
        revise(instruction, capture: captureID)
    }

    func cancelCorrection() {
        guard owned == .revising else { return }
        captureID += 1
        requestTask?.cancel()
        correctionProblem = nil
        owned = .preview
    }

    func setTarget(_ target: VoiceFilingTarget) {
        guard owned == .preview else { return }
        draft?.target = target
        recomputeIsNewSection()
    }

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

    func save() {
        guard !isSaving, owned == .preview, let current = draft else { return }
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

    func cancel() {
        captureID += 1
        requestTask?.cancel()
        dictationSession += 1
        dictationTask?.cancel()
        dictationTask = nil
        recorder.cancel()
        isDictating = false
        dictationProblem = nil
        owned = .idle
        draft = nil
        catalog = []
        filingText = ""
        saveError = nil
        correctionProblem = nil
    }

    private func beginCapture() {
        captureID += 1
        confirmationTask?.cancel()
        lastSaved = nil
    }

    private func file(_ transcript: String, capture: Int) {
        filingText = transcript
        filingDay = VoiceFilingPrompt.dayTitle(for: Date())
        let available = availableRepos
        let dailyRepoID = DailyLocation.agenticRepo(in: repos.repos)?.id
        let day = filingDay
        let filer = self.filer
        requestTask = Task {
            let outcome = await VoiceNoteModel.fileOffMain(
                transcript: transcript, repos: available, dailyRepoID: dailyRepoID, today: day, filer: filer
            )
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
            source: outcome.source,
            filingProblem: outcome.problem
        )
        filingText = ""
        owned = .preview
    }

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
        requestTask = Task {
            let result = await VoiceNoteModel.reviseOffMain(
                proposal, instruction: instruction, repos: available, dailyRepoID: dailyRepoID,
                today: day, filer: filer
            )
            finishRevision(result, capture: capture)
        }
    }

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
                source: outcome.source,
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

    private var dailyOwner: VoiceFilingRepo? {
        catalog.first { repo in repo.files.contains { $0.target == .daily } }
    }

    private func sectionRepo(for target: VoiceFilingTarget, repoID: String?) -> VoiceFilingRepo? {
        target == .daily ? dailyOwner : catalogRepo(repoID)
    }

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
