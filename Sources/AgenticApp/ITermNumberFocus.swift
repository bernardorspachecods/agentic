import AgenticCore
import AppKit

@MainActor
enum ITermNumberFocus {
    static func focus(number: Int) {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: ITermFocus.iTermBundleID).isEmpty,
              let area = ITermPlacement.currentScreenArea(),
              let text = try? AppleScriptRunner.evaluate(ITermWindowScripts.listVisibleWindowFrames()),
              let windowID = TerminalSettings.windowGrid()
                  .windowID(forNumber: number, among: ITermWindowScripts.parseWindowFrames(text), in: area)
        else { return }
        try? AppleScriptRunner.run(ITermWindowScripts.selectWindow(windowID: windowID))
    }
}
