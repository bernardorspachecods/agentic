import AgenticCore
import Foundation

extension NewTaskModel {
    func openSession(target: AddRepoTarget, model: String) {
        guard !isStarting, target.isAllowed(for: .session) else { return }
        guard let folder = folderPath(for: target) else {
            report(Strings.unknownRepo)
            return
        }
        let session: SessionLaunch
        do {
            session = try SessionLaunch(model: model)
        } catch {
            report(NewTaskMessages.message(for: error))
            return
        }
        isStarting = true
        Task {
            let opened = await runLaunch(folder: folder, remember: { NewTaskMemory.rememberOpenModel(session.model) }) {
                session.request(folder: folder, size: $0)
            }
            if opened { closeAddForm() }
            isStarting = false
        }
    }
}
