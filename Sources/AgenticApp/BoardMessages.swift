import AgenticCore

/// Maps every error of the board to the message the user sees. The one place this mapping lives;
/// the model only calls `message(for:)`. Tmux and AppleScript errors keep the wording of the repos flow.
enum BoardMessages {
    static func message(for error: Error) -> String {
        switch error {
        case TaskError.blankTitle:
            return Strings.blankTaskTitle
        case TaskError.unknownTask:
            return Strings.taskGone
        case TaskError.corruptFile(let name):
            return Strings.taskFileUnreadable(name)
        case TaskError.invalidTransition:
            return Strings.taskNotChanged
        case TaskLaunchError.invalidModel:
            return Strings.invalidModel
        case TaskLaunchError.invalidEffort:
            return Strings.invalidEffort
        case TaskLaunchError.reviewerTooLong:
            return Strings.reviewerTooLong(TaskLaunchOptions.maxReviewerLength)
        case BoardModel.StartRefusal.unknownRepo:
            return Strings.unknownRepo
        case BoardModel.StartRefusal.folderMissing(let path):
            return Strings.directoryNotFound(path)
        case BoardModel.StartRefusal.cliMissing:
            return Strings.startCLIMissing
        case is AppleScriptFailure, is TmuxError, is LaunchFailure:
            return RepoMessages.message(for: error)
        default:
            return Strings.boardActionFailed(error.localizedDescription)
        }
    }
}
