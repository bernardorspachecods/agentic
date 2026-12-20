/// Where the open add form came from. It is always the same floating window.
public enum AddPresentation: Equatable, Sendable {
    case none
    /// Opened from the main window.
    case window
    /// Opened from the menu bar or the side panel, where the main window may be closed.
    case quick

    public enum Request: Equatable, Sendable {
        case window
        case quick
    }

    public enum Outcome: Equatable, Sendable {
        case open(AddPresentation)
        case show
        case ignore
    }

    public var isOpen: Bool {
        self != .none
    }

    public func outcome(for request: Request, isStarting: Bool) -> Outcome {
        if isStarting { return .ignore }
        switch self {
        case .none: return .open(request == .window ? .window : .quick)
        case .window, .quick: return .show
        }
    }

    public func showsMessageInWindow(hasMessage: Bool, boardSheetOpen: Bool) -> Bool {
        hasMessage && self == .none && !boardSheetOpen
    }

    public var offeredChoices: [AddTaskChoice] {
        switch self {
        case .none: []
        case .window, .quick: [.note, .add, .start, .session]
        }
    }

    public func canSubmitNote(hasRepository: Bool, text: String) -> Bool {
        switch self {
        case .none: false
        case .window: hasRepository
        case .quick: hasRepository && !NoteRules.isBlank(text)
        }
    }

    public func showsNoteDescription(kept: Bool) -> Bool {
        switch self {
        case .none: false
        case .window: kept
        case .quick: true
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
