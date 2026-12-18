import AgenticCore
import Foundation

extension WindowArranger {
    private static let pollInterval = Duration.milliseconds(150)
    private static let pollTimeout = Duration.seconds(5)
    private static let settleTime = Duration.milliseconds(1500)

    func attach(_ script: String, arrange: NewWindowArrange) async throws -> String? {
        let windows = await Background.run { ITermPlacement.iTermWindowBounds() }
        let before = Set((windows ?? [:]).keys)
        try await Background.runThrowing {
            try OsascriptListing.execute(script, runner: FoundationProcessRunner())
        }
        return await followNewWindows(excluding: before, arrange: arrange)
    }

    private func followNewWindows(excluding before: Set<Int>, arrange: NewWindowArrange) async -> String? {
        var fresh: Set<Int> = []
        var arranged = false
        var problem: String?
        let start = ContinuousClock.now
        var lastNew = start
        while ContinuousClock.now - start < Self.pollTimeout {
            try? await Task.sleep(for: Self.pollInterval)
            if let windows = await Background.run({ ITermPlacement.iTermWindowBounds() }) {
                let newIDs = Set(windows.keys).subtracting(before)
                let frames = await tmuxFrames(windows, looking: newIDs)
                let found = Set(frames.map(\.windowID)).subtracting(before)
                if found.count > fresh.count {
                    fresh = found
                    lastNew = ContinuousClock.now
                    if WindowGrid.arrangesNewWindows(fresh, among: frames, always: arrange.always, repoFolders: arrange.repoFolders) {
                        arranged = true
                        if problem == nil { problem = await submitPointerArrange(arrange) }
                    }
                }
            }
            if !fresh.isEmpty && ContinuousClock.now - lastNew >= Self.settleTime {
                break
            }
        }
        guard arranged else { return problem }
        if problem == nil { problem = await submitPointerArrange(arrange) }
        return problem
    }

    private func submitPointerArrange(_ setting: NewWindowArrange) async -> String? {
        await submit(.arrange(ArrangeRequest(grid: setting.grid, repoFolders: setting.repoFolders, screen: .pointer)))
    }
}
