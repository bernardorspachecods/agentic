public enum AddFormRules {
    public enum Request: Equatable, Sendable {
        case open
        case show
        case ignore
    }

    public static func request(isOpen: Bool, isStarting: Bool) -> Request {
        if isStarting { return .ignore }
        return isOpen ? .show : .open
    }

    public static func canSubmitNote(isOpen: Bool, hasRepository: Bool, text: String) -> Bool {
        isOpen && hasRepository && !NoteRules.isBlank(text)
    }

    public static func openingChoice(requested: AddTaskChoice?, remembered: AddTaskChoice?) -> AddTaskChoice {
        requested ?? remembered ?? .start
    }
}
