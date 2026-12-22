import AgenticCore

enum NewTaskMessages {
    static func message(for error: Error) -> String {
        switch error {
        case TaskLaunchError.invalidModel:
            return Strings.invalidModel
        case TaskLaunchError.invalidEffort:
            return Strings.invalidEffort
        case NewTaskModel.StartRefusal.folderMissing(let path):
            return Strings.directoryNotFound(path)
        case is BkfError, is AppleScriptFailure, is TmuxError, is LaunchFailure:
            return RepoMessages.message(for: error)
        default:
            return Strings.newTaskActionFailed(error.localizedDescription)
        }
    }
}
