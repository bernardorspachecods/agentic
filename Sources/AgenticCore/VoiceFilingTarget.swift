import Foundation

public enum VoiceFilingTarget: Equatable, Hashable, Sendable {
    case note(String)
    case newNote
    case daily

    public var modelValue: String {
        switch self {
        case .note(let id): id
        case .newNote: "new"
        case .daily: "daily"
        }
    }
}
