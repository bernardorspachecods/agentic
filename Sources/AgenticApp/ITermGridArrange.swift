import AgenticCore
import AppKit

@MainActor
enum ITermGridArrange {
    static func arrange(
        grid: WindowGrid, repoFolders: [String],
        on screen: ([WindowFrame]) -> ScreenArea? = { _ in ITermPlacement.currentScreenArea() }
    ) -> String? {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: ITermFocus.iTermBundleID).isEmpty else {
            return Strings.iTermNotRunning
        }
        do {
            let windows = try tmuxWindows()
            guard !windows.isEmpty else { return Strings.noTmuxWindows }
            guard let area = screen(windows) else { return Strings.noScreenForGrid }
            let assignments = grid.assignWindows(windows, in: area, repoFolders: repoFolders)
            try AppleScriptRunner.run(ITermWindowScripts.setBounds(assignments))
            return nil
        } catch {
            return message(for: error)
        }
    }

    private static func tmuxWindows() throws -> [WindowFrame] {
        ITermWindowScripts.parseWindowFrames(try AppleScriptRunner.evaluate(ITermWindowScripts.listTmuxWindows()))
    }

    private static func message(for error: Error) -> String {
        let scriptReason = (error as? AppleScriptFailure).flatMap { $0.message.isEmpty ? nil : $0.message }
        return Strings.arrangeFailed(scriptReason ?? RepoMessages.message(for: error))
    }
}
