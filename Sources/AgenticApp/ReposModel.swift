import AgenticCore
import Foundation
import Observation

/// Coordinates the repository list and the "Open Claude" flow: the list the Settings window edits,
/// the launch from the menu bar panel and the messages to show. Views send intents here and render
/// what it publishes; views never touch the list file, processes or AppleScript. The list file is
/// changed only through `RepoStore`.
@MainActor
@Observable
final class ReposModel {
    let store: RepoStore
    private(set) var repos: [Repo] = []
    /// Set when the list file cannot be read; the Repositories tab shows it instead of the empty state.
    private(set) var listError: String?
    /// True while a launch runs; a second launch cannot start.
    private(set) var isLaunching = false
    /// The message of a failed launch, shown as a native alert by `PanelLaunchAlert`.
    private(set) var launchError: String?
    /// The message of a failed add, remove or folder pick, shown as an alert in the Settings window.
    var listActionError: String?

    init(store: RepoStore = RepoStore(file: RepoStore.defaultURL)) {
        self.store = store
        reload()
    }

    /// True when the repo can be opened now: its folder exists and no launch is running.
    func canOpen(_ repo: Repo) -> Bool {
        !isLaunching && repo.isAvailable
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

    /// "Open Claude" for one repo, from the menu bar panel. Finds tmux and opens the repo's session
    /// off the main thread. When a client already displays the session, the iTerm window that shows
    /// it is brought forward first (best effort, never a failure), so the new window joins it as a
    /// tab. Attaches an iTerm window to the session when no client displays it. Every failure ends
    /// in `launchError`.
    func openClaude(_ repo: Repo) {
        guard canOpen(repo) else { return }
        isLaunching = true
        let size = TerminalSettings.current()
        let placement = TerminalSettings.placement()
        // Read before anything is awaited: the screen is the one under the pointer at the click.
        let area = placement == .system ? nil : ITermPlacement.currentScreenArea()
        Task {
            do {
                if let panes = await Task.detached(operation: { Self.displayedPanes(for: repo) }).value {
                    await ITermFocus.bringForward(panes: panes)
                }
                let launched = try await Task.detached { try Self.openSession(for: repo, size: size) }.value
                if launched.needsAttach {
                    let script = try ITermAttach.script(tmux: launched.tmux, session: repo.sessionName)
                    if let problem = try await ITermPlacement.attach(script, placement: placement, area: area) {
                        launchError = problem
                    }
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

    /// What the tmux step reports: where tmux is and whether a window must be attached.
    struct LaunchOutcome: Sendable {
        let tmux: URL
        let needsAttach: Bool
    }

    /// The pane numbers of the repo's session when it exists and a client displays it, else nil. A
    /// failed query is nil too: the launch that follows reports any real tmux problem itself.
    nonisolated static func displayedPanes(for repo: Repo) -> [Int]? {
        guard let tmux = TmuxLocator.find() else { return nil }
        return (try? TmuxLauncher(tmux: tmux).displayedPaneNumbers(session: repo.sessionName)) ?? nil
    }

    /// Runs the tmux calls. Not on the main actor; it only uses `TmuxLocator` and `TmuxLauncher`.
    /// `size` applies only if this call creates the session.
    nonisolated static func openSession(for repo: Repo, size: TerminalSize) throws -> LaunchOutcome {
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        let outcome = try TmuxLauncher(tmux: tmux, size: size).open(session: repo.sessionName, directory: repo.path)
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
