import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class ReposModel {
    let store: RepoStore
    let client: BkfClient
    private(set) var repos: [Repo] = []
    private(set) var listError: String?
    private(set) var isLaunching = false
    private(set) var launchError: String?
    var listActionError: String?

    init(store: RepoStore = RepoStore(file: RepoStore.defaultURL(for: .current)), client: BkfClient = BkfClient()) {
        self.store = store
        self.client = client
        reload()
    }

    func canOpen(_ repo: Repo) -> Bool {
        !isLaunching && repo.isAvailable
    }

    var hasAvailableRepo: Bool {
        repos.contains(where: \.isAvailable)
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

    func openSession(_ launch: SessionLaunch, folder: String) -> Task<OpenSessionResult, Never>? {
        guard !isLaunching else { return nil }
        isLaunching = true
        let size = TerminalSettings.current()
        let arrange = TerminalSettings.newWindowArrange(repoFolders: repos.map(\.path))
        let client = self.client
        let request = launch.request(folder: folder, size: size)
        return Task {
            let result = await Self.runOpen(request, client: client, arrange: arrange)
            isLaunching = false
            return result
        }
    }

    func openSession(_ launch: SessionLaunch, in repo: Repo) {
        guard canOpen(repo), let task = openSession(launch, folder: repo.path) else { return }
        Task {
            if let message = await task.value.message {
                launchError = message
            }
        }
    }

    func acknowledgeLaunchError() {
        launchError = nil
    }

    private static func runOpen(
        _ request: BkfLaunchRequest, client: BkfClient, arrange: NewWindowArrange
    ) async -> OpenSessionResult {
        do {
            _ = try await RepoSessionFlow.open(folder: request.dir, client: client, arrange: arrange) {
                try client.launch(request)
            }
            return .opened
        } catch {
            return .failed(RepoMessages.message(for: error))
        }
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

enum OpenSessionResult: Equatable {
    case opened
    case failed(String)

    var message: String? {
        switch self {
        case .opened: nil
        case .failed(let message): message
        }
    }
}
