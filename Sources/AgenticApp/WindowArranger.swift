import AgenticCore
import AppKit

actor WindowArranger {
    static let shared = WindowArranger()

    private struct Waiting {
        let job: ArrangeJob
        let finish: CheckedContinuation<String?, Never>
    }

    private var waiting: Waiting?
    private var running = false
    private var catalog = WindowCatalog()
    private var accessAsked = false

    func submit(_ job: ArrangeJob) async -> String? {
        await withCheckedContinuation { finish in
            waiting?.finish.resume(returning: nil)
            waiting = Waiting(job: job, finish: finish)
            guard !running else { return }
            running = true
            Task { await self.drain() }
        }
    }

    private func drain() async {
        while let next = waiting {
            waiting = nil
            let problem = await perform(next.job)
            next.finish.resume(returning: problem)
        }
        running = false
    }

    private func perform(_ job: ArrangeJob) async -> String? {
        switch job {
        case .arrange(let request): return await arrangeWindows(request)
        case .swap(let request): return await swapWindows(request)
        }
    }

    private func arrangeWindows(_ request: ArrangeRequest) async -> String? {
        let windows: [Int: WindowBounds]
        do {
            windows = try await ITermWindowReader.onScreenWindows(scriptWithoutAccess: true)
        } catch WindowMoveFailure.iTermNotRunning {
            return Strings.iTermNotRunning
        } catch {
            return Strings.arrangeFailed(ITermWindowMover.reason(for: error))
        }
        let frames = await tmuxFrames(windows)
        guard !frames.isEmpty else { return Strings.noTmuxWindows }
        let screens = await MainActor.run { ITermPlacement.screenReading() }
        guard let area = request.screen.area(for: frames, in: screens) else { return Strings.noScreenForGrid }
        let assignments = request.grid.assign(windows: frames, opening: request.newWindows, in: area)
        return await move(assignments)
    }

    private func swapWindows(_ request: SwapRequest) async -> String? {
        let frames = await tmuxFrames(request.before)
        let assignments = request.grid.dropAssignments(
            dragging: request.windowID, to: request.point, among: frames, in: request.area
        )
        return await move(assignments)
    }

    func tmuxFrames(_ windows: [Int: WindowBounds], looking extra: Set<Int> = []) async -> [WindowFrame] {
        let reading = catalog.read(windows, at: Date())
        let wanted = Set(reading.needsLookup).union(extra.subtracting(reading.tmuxWindows.map(\.windowID)))
        guard !wanted.isEmpty else { return reading.tmuxWindows }
        let ids = wanted.sorted()
        let lookups = await Background.run {
            ITermWindowScripts.lookups(for: ids, runner: FoundationProcessRunner())
        }
        catalog.merge(lookups, at: Date())
        return catalog.read(windows, at: Date()).tmuxWindows
    }

    private func move(_ assignments: [WindowAssignment]) async -> String? {
        guard !assignments.isEmpty else { return nil }
        let trusted = await accessGranted()
        do {
            try await Background.runThrowing { try ITermWindowMover.move(assignments, trusted: trusted) }
            return nil
        } catch {
            return Strings.arrangeFailed(ITermWindowMover.reason(for: error))
        }
    }

    func accessGranted() async -> Bool {
        if AccessibilityWindows.isTrusted { return true }
        if !accessAsked {
            accessAsked = true
            await MainActor.run { AccessibilityWindows.requestAccess() }
        }
        return false
    }
}
