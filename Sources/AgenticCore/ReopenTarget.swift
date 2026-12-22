import Foundation

public enum ReopenTarget: Equatable, Sendable {
    case sidePanel
    case settings

    public static func choose(sidePanelEnabled: Bool) -> ReopenTarget {
        sidePanelEnabled ? .sidePanel : .settings
    }
}
