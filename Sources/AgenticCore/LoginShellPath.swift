import Foundation

/// The `PATH` of the user's login shell, so `bkf` finds `tmux`, `git`, `claude` and `codex` the way
/// a terminal does. A GUI app starts with a minimal `PATH`, so the login shell is asked once.
public enum LoginShellPath {
    /// The seconds the login shell gets to print its `PATH`.
    public static let timeout: TimeInterval = 5
    /// The shell used when `SHELL` is unset or empty.
    public static let defaultShell = "/bin/zsh"
    /// The directories used when the login shell cannot be asked, before the user's own folder.
    public static let fallbackDirectories = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin", "/usr/sbin", "/sbin"]

    /// The `PATH` read from the login shell once per app run. Later reads reuse this value.
    public static let value: String = read()

    /// The fixed `PATH` used when the login shell cannot be asked: the usual folders and `~/.local/bin`.
    public static func fallback(home: String = NSHomeDirectory()) -> String {
        (fallbackDirectories + ["\(home)/.local/bin"]).joined(separator: ":")
    }

    /// Runs `$SHELL -l -c 'printf %s "$PATH"'` through `runner` and returns its last non-empty line.
    /// Any failure (a missing shell, a timeout, a non-zero status, empty output) gives `fallback`.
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
