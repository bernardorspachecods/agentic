import AgenticCore
import Foundation
import Observation

/// What the board knows about one Working card's pane: its preview, or the text that says none is available.
enum PaneCapture: Equatable, Sendable {
    case preview(PanePreview)
    case unavailable(String)
}

/// Keeps a recent capture of the active pane of each Working card whose task records a tmux window. The board starts
/// it with `resume` and stops it with `pause`, like its own watch. Each round captures in sequence off the main actor
/// and publishes all results at once; a failed capture gets `Strings.panePreviewUnavailable` and stops nothing else.
/// Captures are read only (`TmuxLauncher.capturePane`).
@MainActor
@Observable
final class BoardPanePreviews {
    static let interval: Duration = .seconds(5)

    /// The capture of each Working task with a window, by task id. Tasks that left Working have no entry.
    private(set) var captures: [String: PaneCapture] = [:]
    private var pollTask: Task<Void, Never>?
    /// The tasks of the Working cards, read at each round.
    private var workingTasks: @MainActor () -> [BkfTask] = { [] }

    /// The capture of one task's pane: a preview, the unavailable text, or nil while none has been read yet.
    func capture(forTask id: String) -> PaneCapture? {
        captures[id]
    }

    /// Starts the captures: one at once, then one every `interval`. A running watch only takes the new task source.
    func resume(workingTasks: @escaping @MainActor () -> [BkfTask]) {
        self.workingTasks = workingTasks
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.captureRound()
                try? await Task.sleep(for: Self.interval)
            }
        }
    }

    /// Stops the captures. The last captures stay until the next resume replaces them.
    func pause() {
        pollTask?.cancel()
        pollTask = nil
    }

    /// One round: captures every Working task that records a window, off the main actor, then publishes them. The
    /// results replace the old ones, so a task that left Working loses its capture.
    private func captureRound() async {
        let targets = workingTasks().compactMap(Self.target(for:))
        let results = await Task.detached { Self.captureAll(targets) }.value
        if results != captures { captures = results }
    }

    /// The window and session of a task, when it records a window.
    nonisolated private static func target(for task: BkfTask) -> PaneTarget? {
        guard let window = BoardActions.windowID(for: task) else { return nil }
        return PaneTarget(taskID: task.id, window: window, session: task.session?.tmuxSession)
    }

    /// Captures each target in order. Without a tmux binary every target gets the unavailable text.
    nonisolated private static func captureAll(_ targets: [PaneTarget]) -> [String: PaneCapture] {
        let tmux = TmuxLocator.find()
        var results: [String: PaneCapture] = [:]
        for target in targets {
            results[target.taskID] = capture(target, tmux: tmux)
        }
        return results
    }

    nonisolated private static func capture(_ target: PaneTarget, tmux: URL?) -> PaneCapture {
        guard let tmux else { return .unavailable(Strings.panePreviewUnavailable) }
        do {
            let preview = try TmuxLauncher(tmux: tmux).capturePane(window: target.window, session: target.session)
            return .preview(preview)
        } catch {
            return .unavailable(Strings.panePreviewUnavailable)
        }
    }
}

/// One Working task's window to capture, as the detached read needs it.
private struct PaneTarget: Sendable {
    let taskID: String
    let window: String
    let session: String?
}

extension BoardModel {
    /// The tasks of the Working cards, in board order. The pane previews read them at each round.
    var workingTasks: [BkfTask] {
        let working = columns.first { $0.kind == .working }?.cards ?? []
        return working.compactMap { card in
            if case .task(let task) = card.item { return task }
            return nil
        }
    }
}
