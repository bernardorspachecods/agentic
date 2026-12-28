import Foundation
import AgenticCore

func sidePanelHoverFocusChecks() -> [Outcome] {
    let takes = SidePanelHoverFocus.shouldTakeFocus
    let returns = SidePanelHoverFocus.shouldReturnFocus
    return [
        Outcome(name: "hovering into an open side panel takes focus",
                failure: takes(true, false, true, false, false) ? nil : "entering did not take focus"),
        Outcome(name: "moving within the side panel does not take focus again",
                failure: takes(true, false, true, true, false) ? "re-took focus while inside" : nil),
        Outcome(name: "a hidden side panel does not take focus on hover",
                failure: takes(false, false, true, false, false) ? "hidden panel took focus" : nil),
        Outcome(name: "a pinned side panel does not take focus on hover",
                failure: takes(true, true, true, false, false) ? "pinned panel took focus" : nil),
        Outcome(name: "a side panel that already has focus is not taken again",
                failure: takes(true, false, true, false, true) ? "panel already key was retaken" : nil),
        Outcome(name: "leaving the side panel returns focus it took on hover",
                failure: returns(false, true, true) ? nil : "leaving did not return focus"),
        Outcome(name: "leaving a side panel that never took hover focus returns nothing",
                failure: returns(false, true, false) ? "returned focus it never took" : nil),
        Outcome(name: "staying inside the side panel keeps hover focus",
                failure: returns(true, true, true) ? "returned while inside" : nil),
    ]
}
