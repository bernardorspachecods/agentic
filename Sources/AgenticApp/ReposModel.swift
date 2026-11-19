import AgenticCore
import Foundation
import Observation

/// Coordinates the repos mode and the menu bar's session shortcuts: the list, the selection, the
/// "Open Claude" flow and the message to show. Views send intents here and render what it
/// publishes; views never touch the list file, processes or AppleScript. The list file is changed
/// only through `RepoStore`.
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
    /// The one message source. `errorIsFromPanel` says where it is shown: a native alert presented
    /// by `PanelLaunchAlert` when a launch started in the menu bar panel, otherwise the main window's alert.
    private(set) var errorMessage: String?
    private(set) var errorIsFromPanel = false

    init(store: RepoStore = RepoStore(file: RepoStore.defaultURL)) {
        self.store = store
        reload()
    }

    var selectedRepo: Repo? {
        repos.first { $0.id == selection }
    }

    /// True when the repo can be opened now: its folder exists and no launch is running.
    func canOpen(_ repo: Repo) -> Bool {
        !isLaunching && repo.isAvailable
    }

    /// The message for the main window's alert: nil while the message belongs to the panel.
    var mainWindowErrorMessage: String? {
        errorIsFromPanel ? nil : errorMessage
    }

    // MARK: - Intents

    /// Adds the picked folder and selects it.
    func add(folder url: URL) {
        do {
            let repo = try store.add(path: url.path)
            reload()
            selection = repo.id
        } catch {
            show(RepoMessages.message(for: error), fromPanel: false)
        }
    }

    /// The folder picker failed. A cancelled picker is not an error.
    func importFailed(_ error: Error) {
        if (error as? CocoaError)?.code == .userCancelled { return }
        show(Strings.importFailed, fromPanel: false)
    }

    /// Removes the repo from the list only; its folder is never touched.
    func remove(_ id: String) {
        do {
            try store.remove(id: id)
        } catch {
            show(RepoMessages.message(for: error), fromPanel: false)
            return
        }
        if selection == id { selection = nil }
        reload()
    }

    /// "Open Claude" for one repo, from the main window or the menu bar panel (`fromPanel`). Finds
    /// tmux and opens the repo's session off the main thread, then attaches an iTerm window to it
    /// when no client displays it. Every failure ends in `errorMessage`, shown where the launch
    /// started: the main window's alert, or a native alert for the panel. Selection is not changed.
    func openClaude(_ repo: Repo, fromPanel: Bool = false) {
        guard canOpen(repo) else { return }
        isLaunching = true
        let size = TerminalSettings.current()
        let placement = TerminalSettings.placement()
        // Read before anything is awaited: the screen is the one under the pointer at the click.
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        Task {
            do {
                let launched = try await Task.detached { try Self.openSession(for: repo, size: size) }.value
                if launched.needsAttach {
                    let script = try ITermAttach.script(tmux: launched.tmux, session: repo.sessionName)
                    if let problem = try await ITermPlacement.attach(script, placement: placement, area: area) {
                        show(problem, fromPanel: fromPanel)
                    }
                }
            } catch {
                show(RepoMessages.message(for: error), fromPanel: fromPanel)
            }
            isLaunching = false
        }
    }

    /// Clears the main window's message once its alert is dismissed. A panel message is left alone:
    /// `PanelLaunchAlert` presents it.
    func dismissMainWindowError() {
        guard !errorIsFromPanel else { return }
        errorMessage = nil
    }

    /// Clears a panel message once its alert has been dismissed. Without this the message stays set,
    /// and the same error twice in a row would not be seen as a change, so the second alert would
    /// never appear.
    func acknowledgePanelError() {
        guard errorIsFromPanel else { return }
        errorMessage = nil
        errorIsFromPanel = false
    }

    // MARK: - Private

    /// What the tmux step reports: where tmux is and whether a window must be attached.
    struct LaunchOutcome: Sendable {
        let tmux: URL
        let needsAttach: Bool
    }

    /// Runs the tmux calls. Not on the main actor; it only uses `TmuxLocator` and `TmuxLauncher`.
    /// `size` applies only if this call creates the session.
    nonisolated static func openSession(for repo: Repo, size: TerminalSize) throws -> LaunchOutcome {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        let outcome = try TmuxLauncher(tmux: tmux, size: size).open(session: repo.sessionName, directory: repo.path)
        return LaunchOutcome(tmux: tmux, needsAttach: outcome.needsAttach)
    }

    private func show(_ message: String, fromPanel: Bool) {
        errorMessage = message
        errorIsFromPanel = fromPanel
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
