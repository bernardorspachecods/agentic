import Foundation

public enum LidClosedSetup {
    public static let sudoersPath = "/etc/sudoers.d/agentic-lid-closed"
    static let userPattern = #"^[A-Za-z0-9_][A-Za-z0-9._-]*\z"#

    public static func rule(user: String) -> String? {
        guard user != "ALL", user.range(of: userPattern, options: .regularExpression) != nil else { return nil }
        return "\(user) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
    }

    public static func script(user: String) -> String? {
        guard let rule = rule(user: user) else { return nil }
        return """
        set -e
        t=$(/usr/bin/mktemp)
        trap '/bin/rm -f "$t"' EXIT
        /usr/bin/printf '%s\\n' '\(rule)' > "$t"
        /usr/sbin/visudo -cf "$t"
        /usr/bin/install -o root -g wheel -m 0440 "$t" \(sudoersPath)
        """
    }

    public static func install(user: String, prompt: String, runner: any ProcessRunning) -> Bool {
        guard let script = script(user: user) else { return false }
        let arguments = [
            "-e", "on run argv",
            "-e", "do shell script (item 1 of argv) with prompt (item 2 of argv) with administrator privileges",
            "-e", "end run",
            script, prompt,
        ]
        do {
            let result = try runner.run(
                URL(fileURLWithPath: "/usr/bin/osascript"), arguments: arguments, environment: [:], timeout: 180
            )
            return result.status == 0
        } catch {
            return false
        }
    }
}
