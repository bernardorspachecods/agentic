import AgenticCore
import SwiftUI

extension ShortcutBinding {
    /// The SwiftUI key of this binding.
    var keyEquivalent: KeyEquivalent {
        KeyEquivalent(key)
    }

    var eventModifiers: EventModifiers {
        var result: EventModifiers = []
        if modifiers.contains(.control) { result.insert(.control) }
        if modifiers.contains(.option) { result.insert(.option) }
        if modifiers.contains(.shift) { result.insert(.shift) }
        if modifiers.contains(.command) { result.insert(.command) }
        return result
    }
}

extension View {
    /// Gives a menu command the owner's shortcut for `action`. An action with no binding gets no
    /// `keyboardShortcut` at all, so no key is taken.
    @ViewBuilder
    func shortcut(_ action: ShortcutAction, _ shortcuts: ShortcutSettingsModel) -> some View {
        if let binding = shortcuts.binding(for: action) {
            keyboardShortcut(binding.keyEquivalent, modifiers: binding.eventModifiers)
        } else {
            self
        }
    }
}
