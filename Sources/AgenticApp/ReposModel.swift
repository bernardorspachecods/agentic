import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class ReposModel {
    let store: RepoStore
    private(set) var repos: [Repo] = []
    private(set) var listError: String?
    var listActionError: String?

    init(store: RepoStore = RepoStore(file: RepoStore.defaultURL(for: .current))) {
        self.store = store
        reload()
    }

    func add(folder url: URL) {
        do {
            _ = try store.add(path: url.path)
            reload()
        } catch {
            listActionError = RepoMessages.message(for: error)
        }
    }

    func importFailed(_ error: Error) {
        if FolderPicker.isCancel(error) { return }
        listActionError = Strings.importFailed
    }

    func remove(_ id: String) {
        do {
            try store.remove(id: id)
        } catch {
            listActionError = RepoMessages.message(for: error)
            return
        }
        reload()
    }

    private func reload() {
        do {
            repos = try store.list()
            listError = nil
        } catch {
            repos = []
            listError = RepoMessages.message(for: error)
        }
    }
}
