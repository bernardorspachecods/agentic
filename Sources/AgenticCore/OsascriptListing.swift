import Foundation

public struct AppleScriptFailure: Error, Equatable, Sendable {
    public let number: Int?
    public let message: String

    public init(number: Int?, message: String) {
        self.number = number
        self.message = message
    }
}

public enum OsascriptListing {
    public static let executable = URL(fileURLWithPath: "/usr/bin/osascript")
    public static let timeout: TimeInterval = 5
    public static let actionTimeout: TimeInterval = 30

    public static func arguments(for script: String) -> [String] {
        ["-e", script]
    }

    public static func output(of script: String, runner: any ProcessRunning) -> String {
        do {
            let result = try runner.run(
                executable,
                arguments: arguments(for: script),
                environment: ProcessInfo.processInfo.environment,
                timeout: timeout
            )
            return result.status == 0 ? result.stdout : ""
        } catch {
            return ""
        }
    }

    @discardableResult
    public static func execute(_ script: String, runner: any ProcessRunning,
                               timeout: TimeInterval = actionTimeout) throws -> String {
        let result: ProcessResult
        do {
            result = try runner.run(
                executable,
                arguments: arguments(for: script),
                environment: ProcessInfo.processInfo.environment,
                timeout: timeout
            )
        } catch is ProcessTimedOut {
            throw AppleScriptFailure(number: nil, message: "iTerm did not answer in time.")
        }
        guard result.status == 0 else { throw failure(stderr: result.stderr) }
        return result.stdout
    }

    public static func failure(stderr: String) -> AppleScriptFailure {
        let text = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        let number = text.firstMatch(of: #/\((-?\d+)\)\s*$/#).flatMap { Int($0.1) }
        let message = text
            .replacing(#/\s*\(-?\d+\)\s*$/#, with: "")
            .replacing(#/^\d+:\d+:\s*/#, with: "")
            .replacing(#/^execution error:\s*/#, with: "")
        return AppleScriptFailure(number: number, message: message)
    }
}
