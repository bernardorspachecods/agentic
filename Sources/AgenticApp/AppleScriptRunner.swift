import AppKit

struct AppleScriptFailure: Error, Sendable {
    let number: Int?
    let message: String
}

enum AppleScriptRunner {
    @MainActor
    static func run(_ source: String) throws {
        _ = try evaluate(source)
    }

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
