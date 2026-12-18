import AgenticCore
import AppKit

@MainActor
final class GridDragSwap {
    private enum Phase {
        case idle
        case pressed([Int: WindowBounds])
        case dragging(windowID: Int, before: [Int: WindowBounds])
    }

    private let repos: ReposModel
    private let zone = GridDropZonePanel()
    private var phase = Phase.idle

    init(repos: ReposModel) {
        self.repos = repos
    }

    func start() {
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] event in
            MainActor.assumeIsolated {
                self?.handle(event.type)
            }
        }
    }

    private func handle(_ type: NSEvent.EventType) {
        switch type {
        case .leftMouseDown: pressed()
        case .leftMouseDragged: dragged()
        case .leftMouseUp: released()
        default: break
        }
    }

    private func pressed() {
        guard TerminalSettings.swapsOnDrag(), let windows = ITermPlacement.iTermWindowBounds() else {
            phase = .idle
            return
        }
        phase = .pressed(windows)
    }

    private func dragged() {
        if case .pressed(let before) = phase {
            guard let now = ITermPlacement.iTermWindowBounds(),
                  let windowID = GridDrag.movedWindow(before: before, now: now) else { return }
            phase = .dragging(windowID: windowID, before: before)
        }
        guard case .dragging = phase else { return }
        zone.update(cell: pointerCell())
    }

    private func released() {
        let current = phase
        phase = .idle
        zone.update(cell: nil)
        guard case .dragging(let windowID, let before) = current,
              let point = ITermPlacement.pointerTopLeft(),
              let area = ITermPlacement.currentScreenArea() else { return }
        swapWindows(windowID, before: before, at: point, in: area)
    }

    private func pointerCell() -> WindowBounds? {
        guard let point = ITermPlacement.pointerTopLeft(),
              let area = ITermPlacement.currentScreenArea() else { return nil }
        return TerminalSettings.windowGrid().cell(at: point, in: area)
    }

    private func swapWindows(_ windowID: Int, before: [Int: WindowBounds],
                             at point: (x: Int, y: Int), in area: ScreenArea) {
        let listed = ITermWindowScripts.parseWindowFrames(
            (try? AppleScriptRunner.evaluate(ITermWindowScripts.listTmuxWindows())) ?? ""
        )
        let snapshot = listed.compactMap { frame in
            before[frame.windowID].map { WindowFrame(windowID: frame.windowID, bounds: $0, path: frame.path) }
        }
        let assignments = TerminalSettings.windowGrid().dropAssignments(
            dragging: windowID, to: point, among: snapshot, in: area, repoFolders: repos.repos.map(\.path)
        )
        guard !assignments.isEmpty else { return }
        try? AppleScriptRunner.run(ITermWindowScripts.setBounds(assignments))
    }
}
