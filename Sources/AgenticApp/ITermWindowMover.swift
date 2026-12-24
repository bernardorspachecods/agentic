import AgenticCore

enum ITermWindowMover {
    static func move(_ assignments: [WindowAssignment], trusted: Bool) throws {
        if trusted {
            try AccessibilityWindows.move(assignments)
        } else {
            try OsascriptListing.execute(ITermWindowScripts.setBounds(assignments), runner: FoundationProcessRunner())
        }
    }

    static func reason(for error: Error) -> String {
        if let failure = error as? AppleScriptFailure, !failure.message.isEmpty {
            return failure.message
        }
        if let failure = error as? WindowMoveFailure {
            switch failure {
            case .iTermNotRunning: return Strings.iTermNotRunning
            case .notListed: return Strings.windowNotListed
            case .refused(let code): return Strings.accessibilityRefused(code)
            }
        }
        return RepoMessages.message(for: error)
    }
}
