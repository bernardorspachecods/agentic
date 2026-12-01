import AgenticCore
import Foundation

extension BoardModel {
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
