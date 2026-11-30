import Foundation

/// What a repo in the menu bar does when the owner chooses its action: opens Claude, starts a task, or
/// creates a note. The Settings picker "Menu bar action" stores the raw value. A missing or unknown stored
/// value gives the default, `start`, so a bad entry never changes what the owner gets.
public enum MenuBarAction: String, CaseIterable, Equatable, Sendable {
    /// Opens Claude in the repo's folder.
    case session
    /// Starts a task in the repo: the New To-do form's Task choice.
    case start
    /// Creates a note in the repo: the New To-do form's Note choice.
    case note

    public static let `default`: MenuBarAction = .start

    /// The action a stored value names, or the default when it is nil or not a known value.
    public init(stored: String?) {
        self = stored.flatMap(MenuBarAction.init(rawValue:)) ?? .default
    }

    public var storageValue: String { rawValue }

    /// The choice of the New To-do form that this action asks for.
    public var choice: AddTaskChoice {
        switch self {
        case .session: .session
        case .start: .start
        case .note: .note
        }
    }

    /// Every action, in the order the menu bar shows them as buttons under the list.
    public static let buttonOrder: [MenuBarAction] = [.start, .note, .session]

    /// The two actions that are not this one, in `buttonOrder`: the buttons under the list.
    public var otherActions: [MenuBarAction] {
        Self.buttonOrder.filter { $0 != self }
    }
}

/// Where a menu bar control sits: a repo's row under the header, or one of the buttons under the list.
public enum MenuBarControl: Equatable, Sendable {
    case repoRow
    case button
}

extension MenuBarAction {
    /// Whether the control for this action can be pressed now. Every control needs a repo folder: a row its own, a
    /// button some repo's. Open Claude's row also waits for a running launch. The other two actions, and every
    /// button, wait while the form's sheet is open or a start runs, since the form cannot take their request then.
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
