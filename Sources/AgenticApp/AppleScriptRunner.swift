import AppKit

/// A failed AppleScript run: the error number and message AppleScript reported.
struct AppleScriptFailure: Error, Sendable {
    /// `-1743` is the Automation permission being denied.
    let number: Int?
    let message: String
}

/// The one place the app runs AppleScript. The iTerm scripts go through it. It runs on the main
/// actor, as `NSAppleScript` requires.
enum AppleScriptRunner {
    /// Runs the script and discards its result.
    @MainActor
    static func run(_ source: String) throws {
        _ = try evaluate(source)
    }

    /// Runs the script and returns its text result (empty when the script returns no text).
    @MainActor
    static func evaluate(_ source: String) throws -> String {
        guard let script = NSAppleScript(source: source) else {
            throw AppleScriptFailure(number: nil, message: "")
        }
        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)
        guard let errorInfo else { return result.stringValue ?? "" }
        throw AppleScriptFailure(
            number: errorInfo[NSAppleScript.errorNumber] as? Int,
            message: errorInfo[NSAppleScript.errorMessage] as? String ?? ""
        )
    }
}
