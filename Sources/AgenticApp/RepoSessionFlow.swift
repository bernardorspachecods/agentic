import AgenticCore
import Foundation

@MainActor
enum RepoSessionFlow {
    private static let queue = LaunchQueue()
    private static let closedFormSettle: Duration = .milliseconds(100)

    static func open(
        folder: String, client: BkfClient, arrange: NewWindowArrange,
        launch: @escaping @Sendable () throws -> BkfLaunchOutcome
    ) async throws -> BkfLaunchOutcome {
        try await queue.run({
            let session = try await Task.detached { try client.sessionName(forRepoAt: folder) }.value
            await bringDisplayedWindowForward(session: session)
            return try await Task.detached { try launch() }.value
        }, followUp: { outcome in
            await attach(outcome, arrange: arrange)
        })
    }

    private static func attach(_ outcome: BkfLaunchOutcome, arrange: NewWindowArrange) async {
        if outcome.needsAttach {
            try? await Task.sleep(for: closedFormSettle)
        }
        do {
            if let problem = try await attachWindow(
                session: outcome.session, needsAttach: outcome.needsAttach, arrange: arrange
            ) {
                PanelLaunchAlert.present(problem)
            }
        } catch {
            PanelLaunchAlert.present(RepoMessages.message(for: error))
        }
    }

    private static func bringDisplayedWindowForward(session: String) async {
        if let panes = await Task.detached(operation: { displayedPanes(session: session) }).value {
            await ITermFocus.bringForward(panes: panes)
        }
    }

    private static func attachWindow(
        session: String, needsAttach: Bool, arrange: NewWindowArrange
    ) async throws -> String? {
        guard needsAttach else { return nil }
        guard let tmux = TmuxLocator.find() else { throw LaunchFailure.tmuxNotFound }
        let script = try ITermAttach.script(tmux: tmux, session: session)
        return try await WindowArranger.shared.attach(script, arrange: arrange)
    }

    nonisolated static func displayedPanes(session: String) -> [Int]? {
        guard let tmux = TmuxLocator.find() else { return nil }
        return (try? TmuxLauncher(tmux: tmux).displayedPaneNumbers(session: session)) ?? nil
    }
}
