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

    public static let buttonOrder: [MenuBarAction] = [.start, .note, .session]

    public var otherActions: [MenuBarAction] {
        Self.buttonOrder.filter { $0 != self }
    }
}

public enum MenuBarControl: Equatable, Sendable {
    case repoRow
    case button
}

extension MenuBarAction {
    public func isEnabled(
        at control: MenuBarControl, repoFolderAvailable: Bool, launching: Bool, sheetOpen: Bool, startRunning: Bool
    ) -> Bool {
        guard repoFolderAvailable else { return false }
        let waitsForForm = control == .button || self != .session
        if waitsForForm && (sheetOpen || startRunning) { return false }
        let waitsForLaunch = control == .repoRow && self == .session
        return !(waitsForLaunch && launching)
    }
}
