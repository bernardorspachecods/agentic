import Foundation

public enum LoginShellPath {
    public static let timeout: TimeInterval = 5
    public static let defaultShell = "/bin/zsh"
    public static let fallbackDirectories = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]

    public static let value: String = read()

    public static func fallback(home: String = NSHomeDirectory()) -> String {
        (fallbackDirectories + ["\(home)/.local/bin"]).joined(separator: ":")
    }

    public static func read(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        runner: any ProcessRunning = FoundationProcessRunner(),
        home: String = NSHomeDirectory()
    ) -> String {
        let shellName = environment["SHELL"].flatMap { $0.isEmpty ? nil : $0 } ?? defaultShell
        let shell = URL(fileURLWithPath: shellName)
        guard ExecutableFile.isRunnable(shell) else { return fallback(home: home) }
        do {
            let result = try runner.run(
                shell,
                arguments: ["-l", "-c", "printf %s \"$PATH\""],
                environment: environment,
                timeout: timeout
            )
            guard result.status == 0,
                  let line = result.stdout.components(separatedBy: "\n")
                      .map({ $0.trimmingCharacters(in: .whitespaces) })
                      .last(where: { !$0.isEmpty })
            else { return fallback(home: home) }
            return line
        } catch {
            return fallback(home: home)
        }
    }
}
