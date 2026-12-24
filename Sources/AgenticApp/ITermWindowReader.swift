import AgenticCore
import ApplicationServices

enum ITermWindowReader {
    static func onScreenWindows(scriptWithoutAccess: Bool) async throws -> [Int: WindowBounds] {
        try await Background.runThrowing {
            guard let pid = ITermProcess.pid, let windowIDs = ITermPlacement.onScreenWindowIDs(of: pid) else {
                throw WindowMoveFailure.iTermNotRunning
            }
            guard !windowIDs.isEmpty else { return [:] }
            return OnScreenWindows.bounds(
                onScreen: windowIDs, real: try realBounds(of: pid, scriptWithoutAccess: scriptWithoutAccess)
            )
        }
    }

    private static func realBounds(of pid: pid_t, scriptWithoutAccess: Bool) throws -> [Int: WindowBounds] {
        if AccessibilityWindows.isTrusted { return try AccessibilityWindows.bounds(of: pid) }
        guard scriptWithoutAccess else { throw WindowMoveFailure.refused(AXError.apiDisabled.rawValue) }
        let text = try OsascriptListing.execute(
            ITermWindowScripts.listVisibleWindowFrames(), runner: FoundationProcessRunner(),
            timeout: OsascriptListing.timeout
        )
        let frames = ITermWindowScripts.parseWindowFrames(text)
        return Dictionary(frames.map { ($0.windowID, $0.bounds) }, uniquingKeysWith: { first, _ in first })
    }
}
