import AgenticCore
import AppKit

private let autoArrangePollInterval = Duration.milliseconds(400)

actor WindowChangeWatch {
    private var changes = WindowChanges()

    func observe(_ windows: [Int: WindowBounds], mouseDown: Bool, wanted: Set<WindowChange>) -> Bool {
        !wanted.isDisjoint(with: changes.observe(windows, mouseDown: mouseDown))
    }

    func reset() {
        changes.reset()
    }
}

@MainActor
final class GridAutoArrange {
    private let watch = WindowChangeWatch()
    private var spaceObserver: NSObjectProtocol?

    func start() {
        let watch = watch
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { _ in
            Task { await watch.reset() }
        }
        Task.detached {
            while true {
                try? await Task.sleep(for: autoArrangePollInterval)
                await GridAutoArrange.check(watch)
            }
        }
    }

    private nonisolated static func check(_ watch: WindowChangeWatch) async {
        let wanted = wantedChanges()
        guard !wanted.isEmpty else {
            await watch.reset()
            return
        }
        guard await WindowArranger.shared.accessGranted() else {
            await watch.reset()
            return
        }
        let windows: [Int: WindowBounds]
        do {
            windows = try await ITermWindowReader.onScreenWindows(scriptWithoutAccess: false)
        } catch WindowMoveFailure.iTermNotRunning {
            await watch.reset()
            return
        } catch {
            return
        }
        let mouseDown = await MainActor.run { NSEvent.pressedMouseButtons != 0 }
        guard await watch.observe(windows, mouseDown: mouseDown, wanted: wanted) else { return }
        let request = ArrangeRequest(grid: TerminalSettings.windowGrid(), screen: .mostWindows)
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
