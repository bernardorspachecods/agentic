import AgenticCore

/// The one mapping from a voice note failure to the words shown for it.
enum VoiceNoteMessages {
    static func recording(_ failure: SpeechRecorderFailure) -> String {
        Strings.speechFailure(failure)
    }

    static func filingProblem(for error: Error) -> String {
        if let local = error as? LocalModelError {
            switch local {
            case .noModelAvailable: return Strings.voiceNoteNoModel
            case .modelMissing(let host, _): return Strings.voiceNoteModelMissing(host.label)
            case .requestFailed(let host, _): return Strings.voiceNoteRequestFailed(host.label)
            }
        }
        if error is VoiceFilingError {
            return Strings.voiceNoteBadModelAnswer
        }
        return Strings.voiceNoteFilingFailed
    }

    static func correctionProblem(for error: Error) -> String {
        switch error as? LocalModelError {
        case .noModelAvailable: Strings.voiceNoteCorrectionNoModel
        default: Strings.voiceNoteCorrectionFailed
        }
    }

    static func saveProblem(for error: Error) -> String {
        switch error as? VoiceNoteSaveError {
        case .emptyLine: Strings.voiceNoteEmptyLine
        case .unexpectedNoteName: Strings.voiceNoteNotesNameUnexpected
        case nil: Strings.voiceNoteSaveFailed
        }
    }
}
