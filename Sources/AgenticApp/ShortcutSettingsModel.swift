import AgenticCore
import Foundation
import Observation

/// The app's shortcuts: the menu commands read them, and the Shortcuts tab changes them. Created once in
/// `AgenticMain`. Each applied change is saved to the user's defaults at once, so the menus follow it
/// without a restart. The rules are in Core (`ShortcutSettings`).
@MainActor
@Observable
final class ShortcutSettingsModel {
    private(set) var settings: ShortcutSettings
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.dictionary(forKey: SettingsKeys.shortcutOverrides) as? [String: String] ?? [:]
        settings = ShortcutSettings(stored: stored)
    }

    /// The binding the action responds to now, or nil when it has none.
    func binding(for action: ShortcutAction) -> ShortcutBinding? {
        settings.binding(for: action)
    }

    /// Assigns a binding, or removes the shortcut when `binding` is nil. Only an applied change is saved.
    @discardableResult
    func assign(_ binding: ShortcutBinding?, to action: ShortcutAction) -> ShortcutChange {
        let change = settings.assign(binding, to: action)
        if change == .applied {
            save()
        }
        return change
    }

    func restoreDefaults() {
        settings.restoreDefaults()
        save()
    }

    private func save() {
        defaults.set(settings.stored, forKey: SettingsKeys.shortcutOverrides)
    }
}

extension ShortcutAction {
    /// The name the Shortcuts tab and the conflict message show: the same title as the menu item.
    var title: String {
        switch self {
        case .newNote: Strings.newNote
        case .addSelectionToBoard: Strings.addSelectionToBoard
        case .bold: Strings.bold
        case .showNotes: AppSection.notes.title
        case .showBoard: AppSection.board.title
        case .heading1: Strings.headingItems[0]
        case .heading2: Strings.headingItems[1]
        case .heading3: Strings.headingItems[2]
        case .cardOpenDetails: Strings.openDetails
        case .cardStart: BoardAction.start.title
        case .cardShowWindow: BoardAction.showWindow.title
        case .cardEnterMerge: BoardAction.enterMerge.title
        case .cardLeaveMerge: BoardAction.leaveMerge.title
        case .cardDelete: BoardAction.delete.title
        case .expandAllRepositories: Strings.expandAllRepositories
        case .collapseAllRepositories: Strings.collapseAllRepositories
        }
    }
}

extension ShortcutRefusal {
    /// The reason shown beside a refused binding.
    var message: String {
        switch self {
        case .unsupportedKey: Strings.shortcutUnsupportedKey
        case .needsCommandOrControl: Strings.shortcutNeedsModifier
        case .reserved: Strings.shortcutReserved
        }
    }
}
