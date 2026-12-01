import AVFoundation
import Foundation
import Observation
import Speech
import Synchronization

enum SpeechRecorderState: Equatable {
    case idle
    case preparing
    case recording
    case failed(SpeechRecorderFailure)
}

enum SpeechRecorderFailure: Error, Equatable {
    case microphoneDenied
    case speechDenied
    case localeUnsupported
    case modelInstallFailed
    case audioEngineFailed
}

@MainActor
@Observable
final class SpeechRecorder {
    static let finishTimeout: Double = 3

    private(set) var state: SpeechRecorderState = .idle
    private(set) var transcript = ""

    private let locale: Locale
    private var finalText = ""
    private var volatileText = ""

    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var inputContinuation: AsyncStream<AnalyzerInput>.Continuation?
    @ObservationIgnored private var analyzer: SpeechAnalyzer?
    @ObservationIgnored private var analyzerTask: Task<Void, Never>?
    @ObservationIgnored private var resultsTask: Task<Void, Never>?
    @ObservationIgnored private var readiness: Task<SpeechRecorderFailure?, Never>?

    init(locale: Locale = Locale(identifier: "pt_PT")) {
        self.locale = locale
    }

#if DEBUG
    func renderFixture(state: SpeechRecorderState, transcript: String) {
        self.state = state
        self.transcript = transcript
    }
#endif

    func prepare() async -> SpeechRecorderFailure? {
        if readiness == nil {
            let locale = self.locale
            readiness = Task { await Self.checkReadiness(locale: locale) }
        }
        guard let check = readiness else { return nil }
        let failure = await check.value
        if failure != nil {
            readiness = nil
        }
        return failure
    }

    func start() async {
        guard canStart else { return }
        state = .preparing
        finalText = ""
        volatileText = ""
        transcript = ""
        let failure = await prepare()
        guard case .preparing = state else {
            tearDown(shutDownAnalyzer: true)
            return
        }
        if let failure {
            state = .failed(failure)
        } else if let failure = await startCapture() {
            tearDown(shutDownAnalyzer: true)
            state = .failed(failure)
        } else {
            state = .recording
        }
    }

    func stop() async -> String {
        if case .preparing = state {
            state = .idle
            return ""
        }
        guard case .recording = state else { return "" }
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        inputContinuation?.finish()
        if let analyzer, let resultsTask {
            await Self.runBounded(seconds: Self.finishTimeout) {
                try? await analyzer.finalizeAndFinishThroughEndOfInput()
                await resultsTask.value
            }
        }
        tearDown(shutDownAnalyzer: false)
        state = .idle
        transcript = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        return transcript
    }

    func cancel() {
        tearDown(shutDownAnalyzer: true)
        finalText = ""
        volatileText = ""
        transcript = ""
        state = .idle
    }

    private var canStart: Bool {
        switch state {
        case .idle, .failed: return true
        case .preparing, .recording: return false
        }
    }

    private func startCapture() async -> SpeechRecorderFailure? {
        let transcriber = Self.makeTranscriber(locale: locale)
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            return .audioEngineFailed
        }
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        let (stream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
        self.analyzer = analyzer
        inputContinuation = continuation
        analyzerTask = Task { try? await analyzer.start(inputSequence: stream) }
        resultsTask = Task.detached {
            await Self.readResults(of: transcriber, deliver: Self.updateSink(for: self))
        }
        return startAudio(feeding: continuation, format: format)
    }

    private nonisolated static func checkReadiness(locale: Locale) async -> SpeechRecorderFailure? {
        guard await requestMicrophoneAccess() else { return .microphoneDenied }
        guard await requestSpeechAccess() else { return .speechDenied }

        let transcriber = makeTranscriber(locale: locale)
        let supported = await SpeechTranscriber.supportedLocales
        let wanted = normalized(locale.identifier)
        guard supported.contains(where: { normalized($0.identifier) == wanted }) else {
            return .localeUnsupported
        }
        do {
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
                try await request.downloadAndInstall()
            }
        } catch {
            return .modelInstallFailed
        }
        return nil
    }

    private nonisolated static func makeTranscriber(locale: Locale) -> SpeechTranscriber {
        SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )
    }

    private func startAudio(
        feeding continuation: AsyncStream<AnalyzerInput>.Continuation,
        format: AVAudioFormat
    ) -> SpeechRecorderFailure? {
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let inputFormat = input.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0,
              let converter = AVAudioConverter(from: inputFormat, to: format) else {
            return .audioEngineFailed
        }
        input.installTap(
            onBus: 0,
            bufferSize: 4096,
            format: inputFormat,
            block: Self.tapBlock(feeding: continuation, converter: converter, format: format)
        )
        self.engine = engine
        engine.prepare()
        do {
            try engine.start()
        } catch {
            return .audioEngineFailed
        }
        return nil
    }

    private func tearDown(shutDownAnalyzer: Bool) {
        if shutDownAnalyzer, let analyzer {
            Task { await analyzer.cancelAndFinishNow() }
        }
        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        engine = nil
        inputContinuation?.finish()
        inputContinuation = nil
        analyzerTask?.cancel()
        analyzerTask = nil
        resultsTask?.cancel()
        resultsTask = nil
        analyzer = nil
    }

    private func apply(_ update: TranscriptUpdate) {
        guard case .recording = state else { return }
        switch update {
        case .final(let text):
            finalText += text
            volatileText = ""
        case .volatile(let text):
            volatileText = text
        }
        transcript = finalText + volatileText
    }

    private nonisolated static func requestMicrophoneAccess() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .audio)
    }

    private nonisolated static func requestSpeechAccess() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    private nonisolated static func normalized(_ identifier: String) -> String {
        identifier.replacing("_", with: "-").lowercased()
    }

    private nonisolated static func updateSink(for recorder: SpeechRecorder) -> @Sendable (TranscriptUpdate) -> Void {
        { [weak recorder] update in
            Task { @MainActor in
                recorder?.apply(update)
            }
        }
    }

    private nonisolated static func readResults(
        of transcriber: SpeechTranscriber,
        deliver: @escaping @Sendable (TranscriptUpdate) -> Void
    ) async {
        do {
            for try await result in transcriber.results {
                let text = String(result.text.characters)
                deliver(result.isFinal ? .final(text) : .volatile(text))
            }
        } catch {
            return
        }
    }

    private nonisolated static func tapBlock(
        feeding continuation: AsyncStream<AnalyzerInput>.Continuation,
        converter: AVAudioConverter,
        format: AVAudioFormat
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            guard let converted = convert(buffer, with: converter, to: format),
                  converted.frameLength > 0 else { return }
            continuation.yield(AnalyzerInput(buffer: converted))
        }
    }

    private nonisolated static func convert(
        _ input: AVAudioPCMBuffer,
        with converter: AVAudioConverter,
        to format: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let ratio = format.sampleRate / input.format.sampleRate
        let capacity = AVAudioFrameCount(Double(input.frameLength) * ratio) + 1
        guard let output = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }
        var supplied = false
        var error: NSError?
        let status = converter.convert(to: output, error: &error) { _, inputStatus in
            if supplied {
                inputStatus.pointee = .noDataNow
                return nil
            }
            supplied = true
            inputStatus.pointee = .haveData
            return input
        }
        return status == .error ? nil : output
    }

    private nonisolated static func runBounded(
        seconds: Double,
        _ work: @escaping @Sendable () async -> Void
    ) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let once = ResumeOnce(continuation)
            Task.detached {
                await work()
                once.finish()
            }
            Task.detached {
                try? await Task.sleep(for: .seconds(seconds))
                once.finish()
            }
        }
    }
}

private enum TranscriptUpdate: Sendable {
    case final(String)
    case volatile(String)
}

private final class ResumeOnce: Sendable {
    private let continuation: CheckedContinuation<Void, Never>
    private let resumed = Mutex(false)

    init(_ continuation: CheckedContinuation<Void, Never>) {
        self.continuation = continuation
    }

    func finish() {
        let first = resumed.withLock { flag -> Bool in
            let wasResumed = flag
            flag = true
            return !wasResumed
        }
        if first { continuation.resume() }
    }
}
