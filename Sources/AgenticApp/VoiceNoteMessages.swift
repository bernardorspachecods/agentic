import AgenticCore

/// The one mapping from a voice note failure to the words shown for it.
enum VoiceNoteMessages {
    static func recording(_ failure: SpeechRecorderFailure) -> String {
        Strings.speechFailure(failure)
    }

    static func filingProblem(for error: Error) -> String {
        if let local = error as? LocalModelError {
            switch local {
            case .notInstalled: return Strings.voiceNoteNotInstalled
            case .refused(let reason): return Strings.voiceNoteRefused(reason)
            case .noModelAvailable: return Strings.voiceNoteNoModel
            case .modelMissing: return Strings.voiceNoteModelMissing
            case .requestFailed: return Strings.voiceNoteRequestFailed
            }
        }
        if error is VoiceFilingError {
            return Strings.voiceNoteBadModelAnswer
        }
        return Strings.voiceNoteFilingFailed
    }

    static func correctionProblem(for error: Error) -> String {
        switch error as? LocalModelError {
        case .notInstalled: Strings.voiceNoteCorrectionNotInstalled
        case .refused(let reason): Strings.voiceNoteCorrectionRefused(reason)
        case .noModelAvailable: Strings.voiceNoteCorrectionNoModel
        case .modelMissing: Strings.voiceNoteCorrectionModelMissing
        case .requestFailed, nil: Strings.voiceNoteCorrectionFailed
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
