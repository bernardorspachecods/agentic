extension Strings {
    static let voiceNoteNoModel = "No local model answered, so the note is not filed by a model. Start Ollama on this Mac or on devlab, or choose the repo and section yourself."
    static let voiceNoteBadModelAnswer = "The model's answer could not be read. Choose the repo and section yourself."
    static let voiceNoteFilingFailed = "The note could not be filed automatically. Choose the repo and section yourself."
    static let voiceNoteChooseRepo = "Choose a repo before saving."
    static let voiceNoteEmptyLine = "The note has no text to save."
    static let voiceNoteEditorUnsaved = "The note open in the editor could not be saved first, so this voice note was not filed. Try again."
    static let voiceNoteCorrectionFailed = "The correction could not be applied. The draft is unchanged, so try again or edit it yourself."
    static let voiceNoteCorrectionNoModel = "No local model answered, so the correction was not applied. The draft is unchanged."
    static let voiceNoteSaveFailed = "The voice note could not be saved. The draft is still here, so try again."
    static let voiceNoteNotesNameUnexpected = "The repo's notes file could not be created under its name. Check the repo folder and try again."

    static func voiceNoteModelMissing(_ host: String) -> String {
        "\(host) does not have the model that files voice notes. Choose the repo and section yourself."
    }

    static func voiceNoteRequestFailed(_ host: String) -> String {
        "\(host) did not answer the filing request. Choose the repo and section yourself."
    }

    static let voiceNoteListening = "Listening…"
    static let voiceNoteTypePrompt = "Type or hold space to talk"
    static let voiceNoteKeySpace = "space"
    static let voiceNoteKeyReturn = "return"
    static let voiceNoteKeyEscape = "esc"
    static let voiceNoteActionDictate = "to dictate"
    static let voiceNoteActionFile = "to file"
    static let voiceNoteActionSend = "to send"
    static let voiceNoteActionCancel = "to cancel"
    static let voiceNoteFiling = "Filing…"
    static let voiceNoteChooseRepoPlaceholder = "Choose a repository"
    static let voiceNoteSection = "Section"
    static let voiceNoteSectionMenu = "Existing sections"
    static let voiceNoteNewSection = "New"
    static let voiceNoteLine = "Line"
    static let voiceNoteFile = "File"
    static let voiceNoteNewFile = "New file"
    static let voiceNoteCorrectionPlaceholder = "Tell the model what to change…"
    static let voiceNoteUpdating = "Updating…"

    static func voiceNoteFiledBy(_ host: String) -> String {
        "Filed by \(host)"
    }

    static func voiceNoteSavedTo(repo: String, file: String, section: String) -> String {
        "Saved to \(repo) › \(file) › \(section)"
    }
    static let voiceNoteMenuTitle = "Quick Note"
    static let voiceNoteMenuShortcut = "⌃⌥⌘N"
    static let shortcutUnavailable = "Shortcut unavailable"
}
