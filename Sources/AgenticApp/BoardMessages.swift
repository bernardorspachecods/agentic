import AgenticCore

enum BoardMessages {
    static func message(for error: Error) -> String {
        switch error {
        case TaskLaunchError.invalidModel:
            return Strings.invalidModel
        case TaskLaunchError.invalidEffort:
            return Strings.invalidEffort
        case BoardModel.StartRefusal.folderMissing(let path):
            return Strings.directoryNotFound(path)
        case BacklogWriteError.invalidTitle:
            return Strings.backlogEntryInvalidTitle
        case BacklogWriteError.invalidBody:
            return Strings.backlogEntryInvalidBody
        case BacklogWriteError.unsafeFile:
            return Strings.backlogEntryUnsafe
        case BacklogWriteError.unreadableFile:
            return Strings.backlogEditFailed
        case is BkfError, is AppleScriptFailure, is TmuxError, is LaunchFailure:
            return RepoMessages.message(for: error)
        default:
            return Strings.boardActionFailed(error.localizedDescription)
        }
    }
}
