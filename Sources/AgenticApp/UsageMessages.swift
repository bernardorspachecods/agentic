import AgenticCore

enum UsageMessages {
    static func reason(for error: CodexBarUsageError) -> String {
        switch error {
        case .cliNotFound: Strings.codexBarMissing
        case .commandFailed(let status, _): Strings.usageCommandFailed(status)
        case .timedOut: Strings.usageTimedOut
        case .unrecognizedFormat: Strings.usageUnrecognized
        case .noKnownProvider: Strings.usageNoProvider
        }
    }
}
