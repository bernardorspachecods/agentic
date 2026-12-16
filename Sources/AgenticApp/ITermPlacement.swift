import AgenticCore
import AppKit

@MainActor
enum ITermPlacement {
    static let pollInterval = Duration.milliseconds(150)
    static let pollTimeout = Duration.seconds(5)
    static let settleTime = Duration.milliseconds(1500)

    static func currentScreenArea() -> ScreenArea? {
        let pointer = NSEvent.mouseLocation
        return (NSScreen.screens.first(where: { $0.frame.contains(pointer) }) ?? NSScreen.main).flatMap(area(of:))
    }

    static func screenArea(holdingMostOf windows: [WindowFrame]) -> ScreenArea? {
        let areas = NSScreen.screens.compactMap(area(of:))
        func count(_ area: ScreenArea) -> Int {
            windows.count { window in
                let x = (window.bounds.left + window.bounds.right) / 2
                let y = (window.bounds.top + window.bounds.bottom) / 2
                return (area.x..<area.x + area.width).contains(x) && (area.y..<area.y + area.height).contains(y)
            }
        }
        return areas.max { count($0) < count($1) }
    }

    private static func area(of screen: NSScreen) -> ScreenArea? {
        guard let primary = NSScreen.screens.first else { return nil }
        let frame = screen.visibleFrame
        return ScreenArea.fromAppKit(
            visibleFrame: (frame.minX, frame.minY, frame.width, frame.height),
            primaryScreenHeight: primary.frame.height
        )
    }

    static func attach(_ script: String, arrange: NewWindowArrange) async throws -> String? {
        let before: Set<Int>
        do {
            before = try windowIDs()
        } catch {
            try AppleScriptRunner.run(script)
            return message(for: error)
        }
        try AppleScriptRunner.run(script)
        return await arrangeAsWindowsAppear(excluding: before, arrange: arrange)
    }

    private static func arrangeAsWindowsAppear(excluding before: Set<Int>, arrange: NewWindowArrange) async -> String? {
        var fresh: Set<Int> = []
        var arranged = false
        var problem: String?
        let start = ContinuousClock.now
        var lastNew = start
        while ContinuousClock.now - start < pollTimeout {
            try? await Task.sleep(for: pollInterval)
            let frames = tmuxWindows()
            let found = Set(frames.map(\.windowID)).subtracting(before)
            if found.count > fresh.count {
                fresh = found
                lastNew = ContinuousClock.now
                if WindowGrid.arrangesNewWindows(
                    fresh, among: frames, always: arrange.always, repoFolders: arrange.repoFolders
                ) {
                    arranged = true
                    problem = problem ?? ITermGridArrange.arrange(grid: arrange.grid, repoFolders: arrange.repoFolders)
                }
            }
            if !fresh.isEmpty && ContinuousClock.now - lastNew >= settleTime {
                break
            }
        }
        guard arranged else { return problem }
        return problem ?? ITermGridArrange.arrange(grid: arrange.grid, repoFolders: arrange.repoFolders)
    }

    private static func tmuxWindows() -> [WindowFrame] {
        ITermWindowScripts.parseWindowFrames(
            (try? AppleScriptRunner.evaluate(ITermWindowScripts.listTmuxWindows())) ?? ""
        )
    }

    private static func windowIDs() throws -> Set<Int> {
        ITermWindowScripts.parseWindowIDs(try AppleScriptRunner.evaluate(ITermWindowScripts.listWindowIDs()))
    }

    private static func message(for error: Error) -> String {
        let scriptReason = (error as? AppleScriptFailure).flatMap { $0.message.isEmpty ? nil : $0.message }
        return Strings.placementFailed(scriptReason ?? RepoMessages.message(for: error))
    }
}
