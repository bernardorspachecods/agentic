import AgenticCore

/// The launch failure of the "Open Claude" flow that is not a tmux or AppleScript error.
enum LaunchFailure: Error, Sendable {
    case tmuxNotFound
}

/// Maps every error of the repos flow to the message the user sees. The one place this mapping
/// lives; the model only calls `message(for:)`.
enum RepoMessages {
    static func message(for error: Error) -> String {
        switch error {
        case let error as RepoError:
            return message(for: error)
        case let error as TmuxError:
            return message(for: error)
        case let error as BkfError:
            return message(for: error)
        case let failure as AppleScriptFailure:
            if failure.number == -1743 { return Strings.automationDenied }
            return Strings.scriptFailed(failure.message)
        case is LaunchFailure:
            return Strings.tmuxNotFoundPrefix + TmuxLocator.candidates.joined(separator: ", ")
        default:
            return Strings.repoStoreFailed(error.localizedDescription)
        }
    }

    private static func message(for error: RepoError) -> String {
        switch error {
        case .corruptFile(let url): return Strings.corruptRepoFile(url.path)
        case .pathNotFound(let path): return Strings.pathNotFound(path)
        case .notADirectory(let path): return Strings.notADirectory(path)
        case .duplicate: return Strings.duplicateRepo
        case .blankName: return Strings.blankRepoName
        case .unknownRepo: return Strings.unknownRepo
        }
    }

    private static func message(for error: BkfError) -> String {
        switch error {
        case .notInstalled: return Strings.bkfNotInstalled
        case .refused(let detail): return Strings.bkfRefused(detail)
        case .usage(let detail): return Strings.bkfUsage(detail)
        case .badOutput(let detail): return Strings.bkfBadOutput(detail)
        case .unsupportedSchema(let schema): return Strings.bkfUnsupportedSchema(schema)
        case .timedOut: return Strings.bkfTimedOut
        }
    }

    private static func message(for error: TmuxError) -> String {
        switch error {
        case .invalidSession: return Strings.invalidSession
        case .tmuxNotExecutable(let path): return Strings.tmuxNotExecutable(path)
        case .commandFailed(let step, let status, let stderr):
            let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            return Strings.tmuxStepFailed(step, status: status, detail: detail)
        case .unexpectedOutput(let step, _): return Strings.unexpectedTmuxOutput(step: step)
        }
    }
}
