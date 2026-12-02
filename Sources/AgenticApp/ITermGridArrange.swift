import AgenticCore
import AppKit

@MainActor
enum ITermGridArrange {
    static func arrange(grid: WindowGrid, repoFolders: [String]) -> String? {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: ITermFocus.iTermBundleID).isEmpty else {
            return Strings.iTermNotRunning
        }
        guard let area = ITermPlacement.currentScreenArea() else {
            return Strings.noScreenForGrid
        }
        do {
            let windows = try tmuxWindows()
            guard !windows.isEmpty else { return Strings.noTmuxWindows }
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
