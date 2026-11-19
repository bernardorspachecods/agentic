import AgenticCore
import Foundation
import Observation

/// Coordinates the repos mode: the list, the selection, the "Abrir Claude" flow and the message
/// to show. Views send intents here and render what it publishes; views never touch the list
/// file, processes or AppleScript. The list file is changed only through `RepoStore`.
@MainActor
@Observable
final class ReposModel {
    let store: RepoStore
    private(set) var repos: [Repo] = []
    /// Set when the list file cannot be read; the sidebar shows it instead of the empty state.
    private(set) var listError: String?
    /// The selected repo's id.
    var selection: String?
    /// True while a launch runs; a second launch cannot start.
    private(set) var isLaunching = false
    var errorMessage: String?

    init(store: RepoStore = RepoStore(file: RepoStore.defaultURL)) {
        self.store = store
        reload()
    }

    var selectedRepo: Repo? {
        repos.first { $0.id == selection }
    }

    /// True when the selected repo can be opened now: its folder exists and no launch is running.
    var canOpenSelected: Bool {
        !isLaunching && selectedRepo?.isAvailable == true
    }

    // MARK: - Intents

    /// Adds the picked folder and selects it.
    func add(folder url: URL) {
        do {
            let repo = try store.add(path: url.path)
            reload()
            selection = repo.id
        } catch {
            errorMessage = RepoMessages.message(for: error)
        }
    }

    /// The folder picker failed. A cancelled picker is not an error.
    func importFailed(_ error: Error) {
        if (error as? CocoaError)?.code == .userCancelled { return }
        errorMessage = Strings.importFailed
    }

    /// Removes the repo from the list only; its folder is never touched.
    func remove(_ id: String) {
        do {
            try store.remove(id: id)
        } catch {
            errorMessage = RepoMessages.message(for: error)
            return
        }
        if selection == id { selection = nil }
        reload()
    }

    /// "Abrir Claude": finds tmux and opens the repo's session off the main thread, then attaches
    /// an iTerm window to it when no client displays it. Every failure ends in `errorMessage`.
    func openClaude() {
        guard canOpenSelected, let repo = selectedRepo else { return }
        isLaunching = true
        Task {
            do {
                let launched = try await Task.detached { try Self.openSession(for: repo) }.value
                if launched.needsAttach {
                    try AppleScriptRunner.run(ITermAttach.script(tmux: launched.tmux, session: repo.sessionName))
                }
            } catch {
                errorMessage = RepoMessages.message(for: error)
            }
            isLaunching = false
        }
    }

    // MARK: - Private

    /// What the tmux step reports: where tmux is and whether a window must be attached.
    struct LaunchOutcome: Sendable {
        let tmux: URL
        let needsAttach: Bool
    }

    /// Runs the tmux calls. Not on the main actor; it only uses `TmuxLocator` and `TmuxLauncher`.
    nonisolated static func openSession(for repo: Repo) throws -> LaunchOutcome {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        let outcome = try TmuxLauncher(tmux: tmux).open(session: repo.sessionName, directory: repo.path)
        return LaunchOutcome(tmux: tmux, needsAttach: outcome.needsAttach)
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
