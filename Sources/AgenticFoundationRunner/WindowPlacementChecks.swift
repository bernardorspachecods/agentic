import AgenticCore

func windowPlacementChecks() -> [Outcome] {
    let folders = ["/Users/x/agentic", "/Users/x/bkf"]
    let cell = WindowBounds(left: 0, top: 0, right: 100, bottom: 100)
    func frame(_ id: Int, _ path: String) -> WindowFrame { WindowFrame(windowID: id, bounds: cell, path: path) }
    let windows = [frame(1, "/Users/x/agentic"), frame(2, "/Users/x/bkf/.claude/worktrees/t"), frame(3, "/Users/x/agentic/sub")]
    func arranges(_ new: Set<Int>, _ list: [WindowFrame] = windows, always: Bool = false) -> Bool {
        WindowGrid.arrangesNewWindows(new, among: list, always: always, repoFolders: folders)
    }
    return [
        expectEqual("window placement: primary screen with menu bar and Dock",
                    ScreenArea.fromAppKit(visibleFrame: (0, 70, 1512, 875), primaryScreenHeight: 982),
                    ScreenArea(x: 0, y: 37, width: 1512, height: 874)),
        expectEqual("window placement: screen to the right of the primary",
                    ScreenArea.fromAppKit(visibleFrame: (1512, 0, 1920, 1080), primaryScreenHeight: 982),
                    ScreenArea(x: 1512, y: -98, width: 1920, height: 1079)),
        expectEqual("window placement: screen above the primary has negative y",
                    ScreenArea.fromAppKit(visibleFrame: (0, 982, 1920, 1000), primaryScreenHeight: 982),
                    ScreenArea(x: 0, y: -1000, width: 1920, height: 999)),
        expectEqual("window placement: screen to the left has negative x",
                    ScreenArea.fromAppKit(visibleFrame: (-1920, 0, 1920, 1080), primaryScreenHeight: 982),
                    ScreenArea(x: -1920, y: -98, width: 1920, height: 1079)),
        expectEqual("window placement: the lowest cells stop one line above the Dock, where macOS still lets a window be resized",
                    WindowGrid.resolved(columns: 3, rows: 2, horizontalOverlap: 0, verticalOverlap: 0)
                        .cells(in: ScreenArea.fromAppKit(visibleFrame: (0, 81, 3440, 1328), primaryScreenHeight: 1440))
                        .map(\.bottom).max(), 1358),
        expect("new window: a repo already open arranges the grid", arranges([3])),
        expect("new window: a repo not open yet stays where iTerm put it", !arranges([2])),
        expect("new window: always on arranges a repo not open yet", arranges([2], always: true)),
        expect("new window: no new window arranges nothing", !arranges([], always: true)),
        expect("new window: two new windows of one repo alone do not count as open",
               !arranges([1, 3], [frame(1, "/Users/x/agentic"), frame(3, "/Users/x/agentic/sub")])),
        expect("new window: a window with no path is never open in its repo",
               !arranges([2], [frame(1, ""), frame(2, "")])),
    ]
}
