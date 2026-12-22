import Foundation
import AgenticCore

func reopenTargetChecks() -> [Outcome] {
    [
        expectEqual("reopen target: an enabled side panel opens on reopen",
                    ReopenTarget.choose(sidePanelEnabled: true), .sidePanel),
        expectEqual("reopen target: a disabled side panel opens Settings on reopen",
                    ReopenTarget.choose(sidePanelEnabled: false), .settings),
    ]
}
