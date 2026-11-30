import AgenticCore
import SwiftUI

extension View {
    /// The keyboard of a repo sidebar list, shared by the Board and Notes sidebars. A plain Left or Right press
    /// closes or opens the repo `selectedRepo` names, as `SidebarKeyRule` decides from `rows`. Escape runs
    /// `onEscape`, which is handled when it returns true. A key with Command, Control, Option or Shift, and a key
    /// that changes nothing, is ignored. Attach it to the List before `.searchable`, so the search field's keys
    /// never reach it.
    func sidebarKeyboard(rows: [SidebarRow], selectedRepo: String?, expansion: RepoExpansion,
                         onEscape: @escaping () -> Bool = { false }) -> some View {
        onKeyPress { press in
            sidebarKey(press, rows: rows, selectedRepo: selectedRepo, expansion: expansion, onEscape: onEscape)
        }
    }
}

/// The key handling of both sidebars. Arrow presses carry other modifiers too (the numeric pad's), so only the
/// intersection with the four modifier keys decides.
@MainActor
private func sidebarKey(_ press: KeyPress, rows: [SidebarRow], selectedRepo: String?,
                        expansion: RepoExpansion, onEscape: () -> Bool) -> KeyPress.Result {
    guard press.modifiers.intersection([.command, .control, .option, .shift]).isEmpty else { return .ignored }
    let direction: SidebarKeyRule.Direction
    switch press.key {
    case .leftArrow: direction = .close
    case .rightArrow: direction = .open
    case .escape: return onEscape() ? .handled : .ignored
    default: return .ignored
    }
    let ids = SidebarKeyRule.repoIDs(selected: selectedRepo, direction: direction, rows: rows)
    guard !ids.isEmpty else { return .ignored }
    for id in ids {
        expansion.setExpanded(id, direction == .open)
    }
    return .handled
}
