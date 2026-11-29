import AgenticCore
import Foundation
import Observation

/// Coordinates the repository list and the "Open Claude" flow: the list the Settings window edits,
/// the launch from the menu bar panel and the messages to show. Views send intents here and render
/// what it publishes; views never touch the list file, processes or AppleScript. The list file is
/// changed only through `RepoStore`, and the session is opened only through the `bkf` client.
@MainActor
@Observable
final class ReposModel {
    let store: RepoStore
    /// The `bkf` client that opens the Claude sessions.
    let client: BkfClient
    private(set) var repos: [Repo] = []
    /// Set when the list file cannot be read; the Repositories tab shows it instead of the empty state.
    private(set) var listError: String?
    /// True while a launch runs; a second launch cannot start.
    private(set) var isLaunching = false
    /// The message of a failed launch, shown as a native alert by `PanelLaunchAlert`.
    private(set) var launchError: String?
    /// The message of a failed add, remove or folder pick, shown as an alert in the Settings window.
    var listActionError: String?

    init(store: RepoStore = RepoStore(file: RepoStore.defaultURL(for: .current)), client: BkfClient = BkfClient()) {
        self.store = store
        self.client = client
        reload()
    }

    /// True when the repo can be opened now: its folder exists and no launch is running.
    func canOpen(_ repo: Repo) -> Bool {
        !isLaunching && repo.isAvailable
    }

    /// True when at least one repo's folder exists: the rule that enables "New Task…" in the menu bar panel.
    /// Read from the list itself, so it does not depend on whether the Board was ever loaded.
    var hasAvailableRepo: Bool {
        repos.contains(where: \.isAvailable)
    }

    // MARK: - Intents

    /// Adds the picked folder.
    func add(folder url: URL) {
        do {
            _ = try store.add(path: url.path)
            reload()
        } catch {
            listActionError = RepoMessages.message(for: error)
        }
    }

    /// The folder picker failed. A cancelled picker is not an error.
    func importFailed(_ error: Error) {
        if (error as? CocoaError)?.code == .userCancelled { return }
        listActionError = Strings.importFailed
    }

    /// Removes the repo from the list only; its folder is never touched.
    func remove(_ id: String) {
        do {
            try store.remove(id: id)
        } catch {
            listActionError = RepoMessages.message(for: error)
            return
        }
        reload()
    }

    /// "Open Claude" for one repo, from the menu bar panel. `bkf` names the repo's session and opens
    /// it without a task. When a client already displays the session, the iTerm window that shows it is
    /// brought forward first (best effort, never a failure), so the new window joins it as a tab.
    /// Attaches an iTerm window to the session when no client displays it. Every failure ends in `launchError`.
    func openClaude(_ repo: Repo) {
        guard canOpen(repo) else { return }
        isLaunching = true
        let size = TerminalSettings.current()
        let placement = TerminalSettings.placement()
        // Read before anything is awaited: the screen is the one under the pointer at the click.
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        let client = self.client
        Task {
            do {
                let session = try await Task.detached { try client.sessionName(forRepoAt: repo.path) }.value
                await RepoSessionFlow.bringDisplayedWindowForward(session: session)
                let launched = try await Task.detached {
                    try client.launch(BkfLaunchRequest(agent: .claude, dir: repo.path, size: size))
                }.value
                if let problem = try await RepoSessionFlow.attachWindow(
                    session: launched.session, needsAttach: launched.needsAttach, placement: placement, area: area
                ) {
                    launchError = problem
                }
            } catch {
                launchError = RepoMessages.message(for: error)
            }
            isLaunching = false
        }
    }

    /// Clears the launch message once its alert has been dismissed. Without this the message stays
    /// set, and the same error twice in a row would not be seen as a change, so the second alert
    /// would never appear.
    func acknowledgeLaunchError() {
        launchError = nil
    }

    // MARK: - Private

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
