import Foundation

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

public enum CodexLocator {
    public static let candidates = [
        "/opt/homebrew/bin/codex",
        "/usr/local/bin/codex",
    ]

    public static func find(candidates: [String] = candidates) -> URL? {
        ExecutableFile.first(in: candidates)
    }
}
