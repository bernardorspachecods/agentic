import AgenticCore
import AppKit

/// Places the iTerm window that a launch opens, on the screen the owner is using. It runs only
/// when a launch attached a window and the owner chose a position. It lists the window ids before
/// the attach, and after it moves only the ids that did not exist before. No other window is read,
/// selected, activated or closed. Placement never fails the launch: its problem is returned as a
/// message, and only the attach itself throws.
@MainActor
enum ITermPlacement {
    /// How often the new windows are looked for, and how long before giving up.
    static let pollInterval = Duration.milliseconds(150)
    static let pollTimeout = Duration.seconds(5)
    /// How long without a new window ends the search once at least one was placed.
    static let settleTime = Duration.milliseconds(1500)

    /// The screen the owner is using: the one that contains the mouse pointer, else the main
    /// screen. Its visible area in iTerm's coordinates, or nil when no screen is known. Call it at
    /// the click, before anything is awaited, so the pointer is where the owner clicked.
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

    /// Runs the attach script and then places the windows it created. Without a position (`.system`
    /// or no screen area) it only runs the script. Returns the placement message to show, or nil.
    /// Throws only when the attach script itself fails.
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

    /// Places every window that is not in `before` as soon as it is seen, and keeps looking until
    /// none has appeared for `settleTime` (or `pollTimeout` has passed). The window that shows a tmux
    /// session is usually created after the attach script returns and is then resized to the session's
    /// size; with iTerm's "tabs in the attaching window" preference it is the attach window itself, and
    /// no window appears later. Either way, once the search ends each placed window is placed again with
    /// its final size. Returns the
    /// first problem as a message, or nil. Nothing is shown when no window appeared in time.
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

    /// Reads one window's bounds and moves it to the placement. The size is kept.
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

    /// The reason is AppleScript's own text when it gave one, otherwise the shared message mapping.
    private static func message(for error: Error) -> String {
        let scriptReason = (error as? AppleScriptFailure).flatMap { $0.message.isEmpty ? nil : $0.message }
        return Strings.placementFailed(scriptReason ?? RepoMessages.message(for: error))
    }
}
