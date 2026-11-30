import AgenticCore
import Foundation

/// The New To-do form's Claude choice: opens a session with no task in the folder its repository names, through the
/// launch that Open Claude in the menu bar panel uses (`BoardModel.openSessionInFolder`). The form stays open with its
/// message when the open is refused or fails; it closes once the session opened. The choice itself and the repository are
/// never remembered.
extension BoardModel {
    /// Opens `SessionLaunch.standard` in the folder `target` names. The folder must exist; the controls are disabled
    /// while the open runs (`isStarting`).
    func openSession(target: AddRepoTarget) {
        guard !isStarting, target.isAllowed(for: .session) else { return }
        guard let folder = folderPath(for: target) else {
            report(Strings.unknownRepo)
            return
        }
        do {
            try Self.requireFolder(folder)
        } catch {
            report(BoardMessages.message(for: error))
            return
        }
        guard let launch = openSessionInFolder(.standard, folder) else {
            report(Strings.sessionAlreadyOpening)
            return
        }
        isStarting = true
        Task {
            let result = await launch.value
            isStarting = false
            finishOpenSession(result)
        }
    }

    /// Shows what the open ended with. A failure keeps the form with its message. A session that opened closes the form;
    /// a window problem after the open leaves the session running, so the form closes too and its message is shown:
    /// the window's alert for the sheet, and the panel's own message until its OK.
    private func finishOpenSession(_ result: OpenSessionResult) {
        switch result {
        case .opened:
            closeAddForm()
        case .openedWithMessage(let text):
            report(text)
            closeAddFormAfterLaunch()
        case .failed(let text):
            report(text)
        }
    }
}
