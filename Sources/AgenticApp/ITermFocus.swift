import AgenticCore
import AppKit

/// Brings the iTerm window that already displays a repo's tmux session to the front, so that the
/// tmux window created next joins it as a tab (iTerm puts a new tmux window into the selected
/// window, and only while iTerm is the active app). Everything here is best effort: any problem
/// is swallowed, and the launch then continues exactly as it would without it.
@MainActor
enum ITermFocus {
    private static let iTermBundleID = "com.googlecode.iterm2"
    /// How long iTerm gets to take the selection before the tmux window is created. By hand the new
    /// window joined the repo's window with no wait at all, also when iTerm was activated from
    /// another app, so this is a margin; keep it short, the owner waits for it on every launch.
    static let settleTime = Duration.milliseconds(250)

    /// Finds the window that shows one of `paneNumbers`, selects it and activates iTerm, then waits
    /// `settleTime`. Does nothing, and does not wait, when iTerm is not running (a session shown by
    /// another client must not start iTerm), when no window shows the panes or when a script fails.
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
