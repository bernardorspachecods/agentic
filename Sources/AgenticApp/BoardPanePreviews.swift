import AgenticCore
import Foundation
import Observation

enum PaneCapture: Equatable, Sendable {
    case preview(PanePreview)
    case unavailable(String)
}

@MainActor
@Observable
final class BoardPanePreviews {
    static let interval: Duration = .seconds(5)

    private(set) var captures: [String: PaneCapture] = [:]
    private var pollTask: Task<Void, Never>?
    private var workingTasks: @MainActor () -> [BkfTask] = { [] }

    func capture(forTask id: String) -> PaneCapture? {
        captures[id]
    }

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

    func pause() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func captureRound() async {
        let targets = workingTasks().compactMap(Self.target(for:))
        let results = await Task.detached { Self.captureAll(targets) }.value
        if results != captures { captures = results }
    }

    nonisolated private static func target(for task: BkfTask) -> PaneTarget? {
        guard let window = BoardActions.windowID(for: task) else { return nil }
        return PaneTarget(taskID: task.id, window: window, session: task.session?.tmuxSession)
    }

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

private struct PaneTarget: Sendable {
    let taskID: String
    let window: String
    let session: String?
}

extension BoardModel {
    var workingTasks: [BkfTask] {
        let working = columns.first { $0.kind == .working }?.cards ?? []
        return working.compactMap { card in
            if case .task(let task) = card.item { return task }
            return nil
        }
    }
}
