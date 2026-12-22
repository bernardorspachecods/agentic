public enum AddPresentation: Equatable, Sendable {
    case none
    case quick

    public enum Outcome: Equatable, Sendable {
        case open(AddPresentation)
        case show
        case ignore
    }

    public var isOpen: Bool {
        self != .none
    }

    public func outcome(isStarting: Bool) -> Outcome {
        if isStarting { return .ignore }
        switch self {
        case .none: return .open(.quick)
        case .quick: return .show
        }
    }

    public var offeredChoices: [AddTaskChoice] {
        switch self {
        case .none: []
        case .quick: [.note, .add, .start, .session]
        }
    }

    public func canSubmitNote(hasRepository: Bool, text: String) -> Bool {
        self == .quick && hasRepository && !NoteRules.isBlank(text)
    }

    public var showsNoteDescription: Bool {
        self == .quick
    }

    public func openingChoice(requested: AddTaskChoice?, remembered: AddTaskChoice?) -> AddTaskChoice {
        let offered = offeredChoices
        for candidate in [requested, remembered, .start] {
            if let candidate, offered.contains(candidate) { return candidate }
        }
        return offered.first ?? .start
    }
}
