import AgenticCore
import Foundation

/// The launch steps that "Open Claude" and the board's Start share, so each exists once: bringing the
/// repo's displayed iTerm window forward before a new tmux window is made, and attaching an iTerm
/// window to a session that no client displays. The models that launch call these; views never do.
@MainActor
enum RepoSessionFlow {
    /// Brings the iTerm window that displays the repo's session forward, when a tmux client shows it,
    /// so the tmux window created next joins it as a tab. Best effort: never a failure.
    static func bringDisplayedWindowForward(_ repo: Repo) async {
        if let panes = await Task.detached(operation: { displayedPanes(for: repo) }).value {
            await ITermFocus.bringForward(panes: panes)
        }
    }

    /// Attaches one iTerm window to the repo's session when `needsAttach`, placed with `placement` on
    /// `area`. Returns the placement problem to show, or nil. Throws only when the attach fails.
    static func attachWindow(
        tmux: URL, repo: Repo, needsAttach: Bool, placement: WindowPlacement, area: ScreenArea?
    ) async throws -> String? {
        guard needsAttach else { return nil }
        let script = try ITermAttach.script(tmux: tmux, session: repo.sessionName)
        return try await ITermPlacement.attach(script, placement: placement, area: area)
    }

    /// The pane numbers of the repo's session when it exists and a client displays it, else nil. A
    /// failed query is nil too: the launch that follows reports any real tmux problem itself.
    nonisolated static func displayedPanes(for repo: Repo) -> [Int]? {
        guard let tmux = TmuxLocator.find() else { return nil }
        return (try? TmuxLauncher(tmux: tmux).displayedPaneNumbers(session: repo.sessionName)) ?? nil
    }
}
