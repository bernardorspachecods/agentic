import AgenticCore
import AppKit

@MainActor
final class GridDragSwap {
    private enum Event: Sendable {
        case pressed
        case dragged
        case released
    }

    private enum Phase {
        case idle
        case pressed([Int: WindowBounds])
        case dragging(windowID: Int, before: [Int: WindowBounds])
    }

    private let repos: ReposModel
    private let zone = GridDropZonePanel()
    private var phase = Phase.idle
    private let events: AsyncStream<Event>
    private let feed: AsyncStream<Event>.Continuation

    init(repos: ReposModel) {
        self.repos = repos
        let stream = AsyncStream.makeStream(of: Event.self)
        events = stream.stream
        feed = stream.continuation
    }

    func start() {
        let feed = feed
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { event in
            switch event.type {
            case .leftMouseDown: feed.yield(.pressed)
            case .leftMouseDragged: feed.yield(.dragged)
            case .leftMouseUp: feed.yield(.released)
            default: break
            }
        }
        let events = events
        Task { [weak self] in
            for await event in events {
                guard let self else { return }
                await self.handle(event)
            }
        }
    }

    private func handle(_ event: Event) async {
        switch event {
        case .pressed: await pressed()
        case .dragged: await dragged()
        case .released: released()
        }
    }

    private func pressed() async {
        guard TerminalSettings.swapsOnDrag(),
              let windows = await Background.run({ ITermPlacement.iTermWindowBounds() }) else {
            phase = .idle
            return
        }
        phase = .pressed(windows)
    }

    private func dragged() async {
        if case .pressed(let before) = phase {
            guard let now = await Background.run({ ITermPlacement.iTermWindowBounds() }),
                  let windowID = GridDrag.movedWindow(before: before, now: now) else { return }
            phase = .dragging(windowID: windowID, before: before)
            Task { await WindowChangeWatch.shared.pauseForDrag() }
        }
        guard case .dragging = phase else { return }
        zone.update(cell: pointerCell())
    }

    private func released() {
        let current = phase
        phase = .idle
        zone.update(cell: nil)
        guard case .dragging(let windowID, let before) = current else { return }
        guard let point = ITermPlacement.pointerTopLeft(),
              let area = ITermPlacement.currentScreenArea() else {
            Task { await WindowChangeWatch.shared.endDrag(swappedInGrid: false) }
            return
        }
        let swapped = TerminalSettings.windowGrid().cell(at: point, in: area) != nil
        guard swapped else {
            Task { await WindowChangeWatch.shared.endDrag(swappedInGrid: false) }
            return
        }
        let request = SwapRequest(
            windowID: windowID, before: before, point: point, area: area,
            grid: TerminalSettings.windowGrid(), repoFolders: repos.repos.map(\.path)
        )
        Task {
            _ = await WindowArranger.shared.submit(.swap(request))
            await WindowChangeWatch.shared.endDrag(swappedInGrid: true)
        }
    }

    private func pointerCell() -> WindowBounds? {
        guard let point = ITermPlacement.pointerTopLeft(),
              let area = ITermPlacement.currentScreenArea() else { return nil }
        return TerminalSettings.windowGrid().cell(at: point, in: area)
    }
}
