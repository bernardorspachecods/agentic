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
    /// Whether a repo row of this action can be pressed. Open Claude's row waits for a running launch;
    /// Start Task's and New Note's rows wait for the open form and a running start.
    public func isEnabled(repoFolderAvailable: Bool, launching: Bool, sheetOpen: Bool, startRunning: Bool) -> Bool {
        guard repoFolderAvailable else { return false }
        if self != .session && (sheetOpen || startRunning) { return false }
        return !(self == .session && launching)
    }
}
