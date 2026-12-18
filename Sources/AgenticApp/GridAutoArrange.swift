import AgenticCore
import AppKit

@MainActor
final class GridAutoArrange {
    private static let pollInterval = Duration.milliseconds(400)

    private let repos: ReposModel
    private var changes = WindowChanges()
    private var spaceObserver: NSObjectProtocol?

    init(repos: ReposModel) {
        self.repos = repos
    }

    func start() {
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.changes.reset() }
        }
        Task { [weak self] in
            while true {
                try? await Task.sleep(for: Self.pollInterval)
                guard let self else { return }
                self.check()
            }
        }
    }

    private func check() {
        let wanted = Self.wantedChanges()
        guard !wanted.isEmpty,
              let windows = ITermPlacement.iTermWindowBounds() else {
            changes.reset()
            return
        }
        guard !wanted.isDisjoint(with: changes.observe(windows, mouseDown: NSEvent.pressedMouseButtons != 0)) else { return }
        _ = ITermGridArrange.arrange(
            grid: TerminalSettings.windowGrid(), repoFolders: repos.repos.map(\.path),
            on: ITermPlacement.screenArea(holdingMostOf:)
        )
        changes.reset()
    }

    private static func wantedChanges(_ defaults: UserDefaults = .standard) -> Set<WindowChange> {
        var wanted: Set<WindowChange> = []
        if defaults.bool(forKey: SettingsKeys.gridArrangeOnClose) { wanted.insert(.closed) }
        if defaults.bool(forKey: SettingsKeys.gridArrangeOnMove) { wanted.insert(.moved) }
        return wanted
    }
}
