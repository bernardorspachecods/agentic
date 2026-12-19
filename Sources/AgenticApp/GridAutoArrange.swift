import AgenticCore
import AppKit

private let autoArrangePollInterval = Duration.milliseconds(400)

actor WindowChangeWatch {
    static let shared = WindowChangeWatch()

    private var changes = WindowChanges()

    func observe(_ windows: [Int: WindowBounds], mouseDown: Bool, wanted: Set<WindowChange>) -> Bool {
        !wanted.isDisjoint(with: changes.observe(windows, mouseDown: mouseDown))
    }

    func reset() {
        changes.reset()
    }

    func pauseForDrag() {
        changes.pauseForDrag()
    }

    func endDrag(swappedInGrid: Bool) {
        changes.endDrag(swappedInGrid: swappedInGrid)
    }
}

@MainActor
final class GridAutoArrange {
    private let repos: ReposModel
    private let watch = WindowChangeWatch.shared
    private var spaceObserver: NSObjectProtocol?

    init(repos: ReposModel) {
        self.repos = repos
    }

    func start() {
        let watch = watch
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { _ in
            Task { await watch.reset() }
        }
        let repos = repos
        Task.detached {
            while true {
                try? await Task.sleep(for: autoArrangePollInterval)
                await GridAutoArrange.check(watch, repos)
            }
        }
    }

    private nonisolated static func check(_ watch: WindowChangeWatch, _ repos: ReposModel) async {
        let wanted = wantedChanges()
        guard !wanted.isEmpty else {
            await watch.reset()
            return
        }
        guard let windows = await Background.run({ ITermPlacement.iTermWindowBounds() }) else {
            await watch.reset()
            return
        }
        let mouseDown = await MainActor.run { NSEvent.pressedMouseButtons != 0 }
        guard await watch.observe(windows, mouseDown: mouseDown, wanted: wanted) else { return }
        let request = await MainActor.run {
            ArrangeRequest(grid: TerminalSettings.windowGrid(), repoFolders: repos.repos.map(\.path), screen: .mostWindows)
        }
        _ = await WindowArranger.shared.submit(.arrange(request))
        await watch.reset()
    }

    private nonisolated static func wantedChanges(_ defaults: UserDefaults = .standard) -> Set<WindowChange> {
        var wanted: Set<WindowChange> = []
        if defaults.bool(forKey: SettingsKeys.gridArrangeOnClose) { wanted.insert(.closed) }
        if defaults.bool(forKey: SettingsKeys.gridArrangeOnMove) { wanted.insert(.moved) }
        return wanted
    }
}
