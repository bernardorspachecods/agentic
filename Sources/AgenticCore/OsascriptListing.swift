import Foundation

public enum OsascriptListing {
    public static let executable = URL(fileURLWithPath: "/usr/bin/osascript")
    public static let timeout: TimeInterval = 5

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
}
