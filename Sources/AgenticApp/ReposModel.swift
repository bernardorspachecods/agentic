import AgenticCore
import Foundation
import Observation

/// Coordinates the repository list and the "Open" flow: the list the Settings window edits,
/// the launch from the menu bar panel and the messages to show. Views send intents here and render
/// what it publishes; views never touch the list file, processes or AppleScript. The list file is
/// changed only through `RepoStore`, and the session is opened only through the `bkf` client.
@MainActor
@Observable
final class ReposModel {
    let store: RepoStore
    /// The `bkf` client that opens the agent sessions.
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

    /// True when at least one repo's folder exists: the folder rule of the menu bar panel's buttons under the list.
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
        if FolderPicker.isCancel(error) { return }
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

    /// Opens `launch` in `folder` (a repo's folder, for the menu bar panel's "Open" rows). Returns nil, and does
    /// nothing, when a launch already runs. Otherwise it reads the terminal size, the placement and the screen
    /// area under the pointer, sets `isLaunching`, and returns the task that runs the launch: it clears
    /// `isLaunching` and reports the result. The task sets no `launchError`; the caller decides what to show.
    func openSession(_ launch: SessionLaunch, folder: String) -> Task<OpenSessionResult, Never>? {
        guard !isLaunching else { return nil }
        isLaunching = true
        let size = TerminalSettings.current()
        let placement = TerminalSettings.placement()
        // Read before anything is awaited: the screen is the one under the pointer at the click.
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        let client = self.client
        let request = launch.request(folder: folder, size: size)
        return Task {
            let result = await Self.runOpen(request, client: client, placement: placement, area: area)
            isLaunching = false
            return result
        }
    }

    /// "Open" for one repo from the menu bar panel: `openSession(_:folder:)` for the repo's folder. A message
    /// of the result (a placement problem, a failed attach, or a failed launch) goes to `launchError`, which
    /// `PanelLaunchAlert` shows. Does nothing when the repo cannot be opened now (`canOpen`).
    func openSession(_ launch: SessionLaunch, in repo: Repo) {
        guard canOpen(repo), let task = openSession(launch, folder: repo.path) else { return }
        Task {
            if let message = await task.value.message {
                launchError = message
            }
        }
    }

    /// Clears the launch message once its alert has been dismissed. Without this the message stays
    /// set, and the same error twice in a row would not be seen as a change, so the second alert
    /// would never appear.
    func acknowledgeLaunchError() {
        launchError = nil
    }

    // MARK: - Private

    /// The launch of one session: names the session, brings the iTerm window that displays it forward, runs
    /// `bkf launch`, then attaches a window when no client displays the session. Failing before `bkf launch`
    /// returned means nothing was launched; a problem after that is reported with the session already open.
    private static func runOpen(
        _ request: BkfLaunchRequest, client: BkfClient, placement: WindowPlacement, area: ScreenArea?
    ) async -> OpenSessionResult {
        let launched: BkfLaunchOutcome
        do {
            let session = try await Task.detached { try client.sessionName(forRepoAt: request.dir) }.value
            await RepoSessionFlow.bringDisplayedWindowForward(session: session)
            launched = try await Task.detached { try client.launch(request) }.value
        } catch {
            return .failed(RepoMessages.message(for: error))
        }
        do {
            if let problem = try await RepoSessionFlow.attachWindow(
                session: launched.session, needsAttach: launched.needsAttach, placement: placement, area: area
            ) {
                return .openedWithMessage(problem)
            }
            return .opened
        } catch {
            return .openedWithMessage(RepoMessages.message(for: error))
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

/// How a session open ended. The message of the two failure cases is shown to the owner.
enum OpenSessionResult: Equatable {
    /// The session is open and its window (if one was needed) is attached.
    case opened
    /// The session is open, and something after the launch needs the owner to know: a placement problem or an attach error.
    case openedWithMessage(String)
    /// Nothing was launched.
    case failed(String)

    /// The message to show, or nil when the open went through quietly.
    var message: String? {
        switch self {
        case .opened: nil
        case .openedWithMessage(let message), .failed(let message): message
        }
    }
}
