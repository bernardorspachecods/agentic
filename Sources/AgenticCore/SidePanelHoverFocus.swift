import Foundation

public enum SidePanelHoverFocus {
    public static func shouldTakeFocus(panelVisible: Bool, pinned: Bool, pointerInside: Bool, wasInside: Bool,
                                       panelIsKey: Bool) -> Bool {
        panelVisible && !pinned && pointerInside && !wasInside && !panelIsKey
    }

    public static func shouldReturnFocus(pointerInside: Bool, wasInside: Bool, tookFocusOnHover: Bool) -> Bool {
        !pointerInside && wasInside && tookFocusOnHover
    }
}
