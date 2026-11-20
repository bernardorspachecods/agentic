import AgenticCore
import Foundation

/// The launch steps that "Open Claude" and the board's Start share, so each exists once: bringing the
/// iTerm window that displays a session forward before a new tmux window is made, and attaching an iTerm
/// window to a session that no client displays. The session names are the ones `bkf` gives. The models
/// that launch call these; views never do.
@MainActor
enum RepoSessionFlow {
    /// Brings the iTerm window that displays `session` forward, when a tmux client shows it, so the tmux
    /// window created next joins it as a tab. Best effort: never a failure.
    static func bringDisplayedWindowForward(session: String) async {
        if let panes = await Task.detached(operation: { displayedPanes(session: session) }).value {
            await ITermFocus.bringForward(panes: panes)
        }
    }

    /// Attaches one iTerm window to `session` when `needsAttach`, placed with `placement` on `area`.
    /// Returns the placement problem to show, or nil. Throws when tmux is missing or the attach fails.
    static func attachWindow(
        session: String, needsAttach: Bool, placement: WindowPlacement, area: ScreenArea?
    ) async throws -> String? {
        guard needsAttach else { return nil }
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        let script = try ITermAttach.script(tmux: tmux, session: session)
        return try await ITermPlacement.attach(script, placement: placement, area: area)
    }

    /// The pane numbers of `session` when it exists and a client displays it, else nil. A failed query
    /// is nil too: the launch that follows reports any real tmux problem itself.
    nonisolated static func displayedPanes(session: String) -> [Int]? {
        guard let tmux = TmuxLocator.find() else { return nil }
        return (try? TmuxLauncher(tmux: tmux).displayedPaneNumbers(session: session)) ?? nil
    }
}
