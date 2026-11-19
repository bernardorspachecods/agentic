import Foundation

/// The one single-quote rule for text that is typed into a shell: wrapped in `'`, with each inner `'`
/// written as `'\''`. Every command line Agentic builds for the shell quotes its variable parts with it.
enum ShellQuote {
    static func quote(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
