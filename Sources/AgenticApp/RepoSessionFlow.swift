import AgenticCore
import Foundation

@MainActor
enum RepoSessionFlow {
    static func bringDisplayedWindowForward(session: String) async {
        if let panes = await Task.detached(operation: { displayedPanes(session: session) }).value {
            await ITermFocus.bringForward(panes: panes)
        }
    }

    static func attachWindow(
        session: String, needsAttach: Bool, placement: WindowPlacement, area: ScreenArea?
    ) async throws -> String? {
        guard needsAttach else { return nil }
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        let script = try ITermAttach.script(tmux: tmux, session: session)
        return try await ITermPlacement.attach(script, placement: placement, area: area)
    }

    nonisolated static func displayedPanes(session: String) -> [Int]? {
        guard let tmux = TmuxLocator.find() else { return nil }
        return (try? TmuxLauncher(tmux: tmux).displayedPaneNumbers(session: session)) ?? nil
    }
}
