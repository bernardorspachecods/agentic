import AgenticCore
import AppKit

@MainActor
enum ITermPlacement {
    static let pollInterval = Duration.milliseconds(150)
    static let pollTimeout = Duration.seconds(5)
    static let settleTime = Duration.milliseconds(1500)

    static func currentScreenArea() -> ScreenArea? {
        let pointer = NSEvent.mouseLocation
        guard let primary = NSScreen.screens.first,
              let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main else {
            return nil
        }
        let frame = screen.visibleFrame
        return ScreenArea.fromAppKit(
            visibleFrame: (frame.minX, frame.minY, frame.width, frame.height),
            primaryScreenHeight: primary.frame.height
        )
    }

    static func attach(_ script: String, placement: WindowPlacement, area: ScreenArea?) async throws -> String? {
        guard let area, placement != .system else {
            try AppleScriptRunner.run(script)
            return nil
        }
        let before: Set<Int>
        do {
            before = try windowIDs()
        } catch {
            try AppleScriptRunner.run(script)
            return message(for: error)
        }
        try AppleScriptRunner.run(script)
        return await placeNewWindows(excluding: before, placement: placement, area: area)
    }

    private static func placeNewWindows(
        excluding before: Set<Int>, placement: WindowPlacement, area: ScreenArea
    ) async -> String? {
        var placed: Set<Int> = []
        var problem: String?
        let start = ContinuousClock.now
        var lastNew = start
        while ContinuousClock.now - start < pollTimeout {
            try? await Task.sleep(for: pollInterval)
            let fresh = ((try? windowIDs()) ?? []).subtracting(before).subtracting(placed)
            for id in fresh.sorted() {
                placed.insert(id)
                lastNew = ContinuousClock.now
                problem = problem ?? placeReportingProblem(id, placement: placement, area: area)
            }
            if !placed.isEmpty && ContinuousClock.now - lastNew >= settleTime {
                break
            }
        }
        for id in placed.sorted() {
            problem = problem ?? placeReportingProblem(id, placement: placement, area: area)
        }
        return problem
    }

    private static func placeReportingProblem(_ id: Int, placement: WindowPlacement, area: ScreenArea) -> String? {
        do {
            try place(id, placement: placement, area: area)
            return nil
        } catch {
            return message(for: error)
        }
    }

    private static func place(_ id: Int, placement: WindowPlacement, area: ScreenArea) throws {
        let text = try AppleScriptRunner.evaluate(ITermWindowScripts.readBounds(windowID: id))
        guard let current = ITermWindowScripts.parseBounds(text) else {
            throw AppleScriptFailure(number: nil, message: Strings.unreadableWindowBounds)
        }
        guard let target = placement.bounds(windowWidth: current.width, windowHeight: current.height, in: area) else {
            return
        }
        try AppleScriptRunner.run(ITermWindowScripts.setBounds(windowID: id, target))
    }

    private static func windowIDs() throws -> Set<Int> {
        ITermWindowScripts.parseWindowIDs(try AppleScriptRunner.evaluate(ITermWindowScripts.listWindowIDs()))
    }

    private static func message(for error: Error) -> String {
        let scriptReason = (error as? AppleScriptFailure).flatMap { $0.message.isEmpty ? nil : $0.message }
        return Strings.placementFailed(scriptReason ?? RepoMessages.message(for: error))
    }
}
