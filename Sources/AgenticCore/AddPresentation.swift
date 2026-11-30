/// Where the "New To-do" form is shown: nowhere, the main window's sheet (the toolbar "+"), or the floating
/// panel that the menu bar's Start Task and New Note rows and buttons open. One value says it, so the form is
/// never open in two places.
public enum AddPresentation: Equatable, Sendable {
    case none
    case sheet
    case panel

    /// The place a request to open the form asks for: the main window's sheet, or the panel.
    public enum Request: Equatable, Sendable {
        case sheet
        case panel
    }

    /// What a request does: the form opens in the place it asks for, the open panel is brought forward, or nothing happens.
    public enum Outcome: Equatable, Sendable {
        case openSheet
        case openPanel
        case showPanel
        case ignore
    }

    /// True while the form is shown in some place. The board's keys and drops do nothing then.
    public var isOpen: Bool {
        self != .none
    }

    /// What a request to open the form does here. A running start does nothing. Nothing open takes the request. An
    /// open panel is brought forward with its form and text as they are, so a new draft is dropped. An open sheet takes
    /// no request.
    public func outcome(for request: Request, isStarting: Bool) -> Outcome {
        if isStarting { return .ignore }
        switch self {
        case .none: return request == .sheet ? .openSheet : .openPanel
        case .panel: return .showPanel
        case .sheet: return .ignore
        }
    }

    /// Whether the main window shows the board's message as its alert. Only when no form is open: an open form shows
    /// its own message, with its OK, since a window's alert cannot present over its own sheet. `boardSheetOpen` says
    /// whether the Start Task or the card detail sheet is shown, which shows its own message the same way. A start that
    /// failed closes the sheet first, so its message then shows as the alert.
    public func showsMessageInWindow(hasMessage: Bool, boardSheetOpen: Bool) -> Bool {
        hasMessage && self == .none && !boardSheetOpen
    }

    /// The choices the form offers here, in the order its control shows them: Note, To-do, Task and Claude in both places.
    public var offeredChoices: [AddTaskChoice] {
        switch self {
        case .none: []
        case .sheet, .panel: [.note, .add, .start, .session]
        }
    }

    /// Whether Note can be created here: the place is open and the form has a repository. The panel's Note also needs
    /// text, so its Create stays disabled while the description is blank; the sheet's may be blank.
    public func canSubmitNote(hasRepository: Bool, text: String) -> Bool {
        switch self {
        case .none: false
        case .sheet: hasRepository
        case .panel: hasRepository && !NoteRules.isBlank(text)
        }
    }

    /// Whether the description shows under Note. The panel always shows it; the sheet shows it once `kept`, that is once
    /// it held text when Note was chosen.
    public func showsNoteDescription(kept: Bool) -> Bool {
        switch self {
        case .none: false
        case .sheet: kept
        case .panel: true
        }
    }

    /// The choice the form opens on: the requested one (a selection's To-do or Task, or the Note of a "+" in Notes),
    /// else the remembered one, else Task. A choice this place does not offer is skipped. The first offered choice is
    /// the last resort.
    public func openingChoice(requested: AddTaskChoice?, remembered: AddTaskChoice?) -> AddTaskChoice {
        let offered = offeredChoices
        for candidate in [requested, remembered, .start] {
            if let candidate, offered.contains(candidate) { return candidate }
        }
        return offered.first ?? .start
    }
}
