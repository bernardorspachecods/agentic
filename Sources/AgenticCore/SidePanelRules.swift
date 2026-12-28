import Foundation

public struct SidePanelFacts: Equatable, Sendable {
    public var isOpen: Bool
    public var pinned: Bool
    public var pointerInside: Bool
    public var hasKeyboardFocus: Bool
    public var menuOrSheetOpen: Bool
    public var pointerHasEntered: Bool

    public init(isOpen: Bool, pinned: Bool, pointerInside: Bool, hasKeyboardFocus: Bool, menuOrSheetOpen: Bool,
                pointerHasEntered: Bool) {
        self.isOpen = isOpen
        self.pinned = pinned
        self.pointerInside = pointerInside
        self.hasKeyboardFocus = hasKeyboardFocus
        self.menuOrSheetOpen = menuOrSheetOpen
        self.pointerHasEntered = pointerHasEntered
    }
}

public enum SidePanelRules {
    public static func shouldClose(_ facts: SidePanelFacts) -> Bool {
        facts.isOpen && !facts.pinned && !facts.pointerInside && !facts.menuOrSheetOpen
            && (facts.pointerHasEntered || !facts.hasKeyboardFocus)
    }

    public static func escapeCloses(_ facts: SidePanelFacts) -> Bool {
        facts.isOpen && !facts.pinned
    }

    public enum HotKeyAction: Equatable, Sendable {
        case open
        case raise
        case close
    }

    /// A pinned panel without the keyboard may be behind other windows, where closing it would look like nothing.
    public static func hotKeyAction(_ facts: SidePanelFacts) -> HotKeyAction {
        guard facts.isOpen else { return .open }
        return facts.pinned && !facts.hasKeyboardFocus ? .raise : .close
    }

    /// An open pinned panel is an ordinary window, which the tab would be drawn over.
    public static func showsTab(isEnabled: Bool, isOpen: Bool, pinned: Bool) -> Bool {
        isEnabled && !(isOpen && pinned)
    }
}
