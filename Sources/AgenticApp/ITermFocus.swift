import AgenticCore
import AppKit

@MainActor
enum ITermFocus {
    nonisolated static let iTermBundleID = "com.googlecode.iterm2"
    static let settleTime = Duration.milliseconds(250)

    static func bringForward(panes paneNumbers: [Int]) async {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: iTermBundleID).isEmpty,
              let windowID = windowID(showing: paneNumbers) else { return }
        do {
            try AppleScriptRunner.run(ITermWindowScripts.selectWindow(windowID: windowID))
        } catch {
            return
        }
        try? await Task.sleep(for: settleTime)
    }

    private static func windowID(showing paneNumbers: [Int]) -> Int? {
        guard let text = try? AppleScriptRunner.evaluate(ITermWindowScripts.windowShowingTmuxPanes(paneNumbers)) else {
            return nil
        }
        return ITermWindowScripts.parseWindowID(text)
    }
}
