public enum AddPresentation: Equatable, Sendable {
    case none
    case sheet
    case panel

    public enum Request: Equatable, Sendable {
        case sheet
        case panel
    }

    public enum Outcome: Equatable, Sendable {
        case openSheet
        case openPanel
        case showPanel
        case ignore
    }

    public var isOpen: Bool {
        self != .none
    }

    public func outcome(for request: Request, isStarting: Bool) -> Outcome {
        if isStarting { return .ignore }
        switch self {
        case .none: return request == .sheet ? .openSheet : .openPanel
        case .panel: return .showPanel
        case .sheet: return .ignore
        }
    }

    public func showsMessageInWindow(hasMessage: Bool, boardSheetOpen: Bool) -> Bool {
        hasMessage && self == .none && !boardSheetOpen
    }

    public var offeredChoices: [AddTaskChoice] {
        switch self {
        case .none: []
        case .sheet, .panel: [.note, .add, .start, .session]
        }
    }

    public func canSubmitNote(hasRepository: Bool, text: String) -> Bool {
        switch self {
        case .none: false
        case .sheet: hasRepository
        case .panel: hasRepository && !NoteRules.isBlank(text)
        }
    }

    public func showsNoteDescription(kept: Bool) -> Bool {
        switch self {
        case .none: false
        case .sheet: kept
        case .panel: true
        }
    }

    public func openingChoice(requested: AddTaskChoice?, remembered: AddTaskChoice?) -> AddTaskChoice {
        let offered = offeredChoices
        for candidate in [requested, remembered, .start] {
            if let candidate, offered.contains(candidate) { return candidate }
        }
        return offered.first ?? .start
    }
}
