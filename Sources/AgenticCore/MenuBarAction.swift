import Foundation

public enum MenuBarAction: String, CaseIterable, Equatable, Sendable {
    case session
    case start
    case note

    public static let `default`: MenuBarAction = .start

    public init(stored: String?) {
        self = stored.flatMap(MenuBarAction.init(rawValue:)) ?? .default
    }

    public var storageValue: String { rawValue }

    public var choice: AddTaskChoice {
        switch self {
        case .session: .session
        case .start: .start
        case .note: .note
        }
    }
}

extension MenuBarAction {
    public static func isEnabled(repoFolderAvailable: Bool, startRunning: Bool) -> Bool {
        repoFolderAvailable && !startRunning
    }
}
