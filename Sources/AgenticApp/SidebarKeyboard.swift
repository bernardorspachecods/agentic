import AgenticCore
import SwiftUI

extension View {
    func sidebarKeyboard(rows: [SidebarRow], selectedRepo: String?, expansion: RepoExpansion,
                         onEscape: @escaping () -> Bool = { false }) -> some View {
        onKeyPress { press in
            sidebarKey(press, rows: rows, selectedRepo: selectedRepo, expansion: expansion, onEscape: onEscape)
        }
    }
}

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
