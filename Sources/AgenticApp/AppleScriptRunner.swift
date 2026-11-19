import AppKit

/// A failed AppleScript run: the error number and message AppleScript reported.
struct AppleScriptFailure: Error, Sendable {
    /// `-1743` is the Automation permission being denied.
    let number: Int?
    let message: String
}

/// The one place the app runs AppleScript. Only the iTerm attach script goes through it. It runs
/// on the main actor, as `NSAppleScript` requires.
enum AppleScriptRunner {
    @MainActor
    static func run(_ source: String) throws {
        guard let script = NSAppleScript(source: source) else {
            throw AppleScriptFailure(number: nil, message: "")
        }
        var errorInfo: NSDictionary?
        _ = script.executeAndReturnError(&errorInfo)
        guard let errorInfo else { return }
        throw AppleScriptFailure(
            number: errorInfo[NSAppleScript.errorNumber] as? Int,
            message: errorInfo[NSAppleScript.errorMessage] as? String ?? ""
        )
    }
}
