import Foundation

/// Signs in to Codex again by running `codex login` in a new iTerm window, in the owner's login shell.
/// CodexBar reads Codex's sign-in itself; Agentic never reads or writes it, it only starts the command
/// that the owner then completes in the browser. The window stays open after the command, so its result
/// is visible. Text only: nothing here runs the script.
public enum CodexLogin {
    public static func script(codex: URL) -> String {
        let command = ITermAttach.shellWord(codex.path) + " login"
        return """
        tell application "iTerm"
            activate
            set loginWindow to (create window with default profile)
            tell current session of loginWindow
                write text "\(ITermAttach.appleScriptText(command))"
            end tell
        end tell
        """
    }
}

/// Finds the Codex command line. A GUI app does not inherit the shell's PATH, so the usual install
/// locations are listed explicitly.
public enum CodexLocator {
    public static let candidates = [
        "/opt/homebrew/bin/codex",
        "/usr/local/bin/codex",
    ]

    /// The first candidate that is runnable, or nil when none is.
    public static func find(candidates: [String] = candidates) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
