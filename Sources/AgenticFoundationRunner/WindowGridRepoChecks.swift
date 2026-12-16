import AgenticCore

func windowGridRepoChecks() -> [Outcome] {
    let area = ScreenArea(x: 0, y: 25, width: 1728, height: 1000)
    let grid = WindowGrid.default
    let cells = grid.cells(in: area)
    let folders = ["/Users/x/agentic", "/Users/x/bkf", "/Users/x/desmor-hub"]
    func frame(_ id: Int, _ cell: Int, _ path: String) -> WindowFrame {
        WindowFrame(windowID: id, bounds: cells[cell], path: path)
    }
    func bounds(of result: [WindowAssignment], _ id: Int) -> WindowBounds? {
        result.first { $0.windowID == id }?.bounds
    }
    let owner = [
        frame(1, 1, "/Users/x/desmor-hub"), frame(2, 3, "/Users/x/desmor-hub"),
        frame(3, 0, "/Users/x/agentic"), frame(4, 4, "/Users/x/agentic"),
        frame(5, 2, "/Users/x/bkf"), frame(6, 5, "/Users/x/bkf"),
    ]
    let ownerResult = grid.assignWindows(owner, in: area, repoFolders: folders)
    let ownerAgain = grid.assignWindows(owner.map { WindowFrame(windowID: $0.windowID, bounds: bounds(of: ownerResult, $0.windowID) ?? $0.bounds, path: $0.path) },
                                        in: area, repoFolders: folders)
    let groupOfThree = [frame(1, 0, "/Users/x/a"), frame(2, 1, "/Users/x/a"), frame(3, 2, "/Users/x/a"),
                        frame(4, 5, "/Users/x/b")]
    let threeResult = grid.assignWindows(groupOfThree, in: area, repoFolders: [])
    let groupColumns = Set(threeResult.filter { $0.windowID <= 3 }.map(\.bounds.left))
    let loneColumn = threeResult.first { $0.windowID == 4 }?.bounds.left
    let fourRepos = (1...8).map { frame($0, $0 % 6, "/Users/x/r\(($0 + 1) / 2)") }
    let mixed = [frame(1, 0, "/Users/x/g"), frame(2, 1, "/Users/x/g"), frame(3, 2, "/Users/x/g"),
                 frame(4, 3, "/Users/x/s4"), frame(5, 4, "/Users/x/s5"), frame(6, 5, "/Users/x/s6"),
                 frame(7, 0, "/Users/x/s7")]
    return [
        expectEqual("window repo: the owner's windows land in the owner's layout",
                    [1, 2, 3, 4, 5, 6].map { bounds(of: ownerResult, $0) },
                    [cells[1], cells[4], cells[0], cells[3], cells[2], cells[5]].map { Optional($0) }),
        expectEqual("window repo: the owner's layout is a no-op when run again", ownerAgain, ownerResult),
        expectEqual("window repo: a group of three with two rows takes two whole columns",
                    groupColumns.count == 2 && loneColumn != nil && !groupColumns.contains(loneColumn ?? -1), true),
        expectEqual("window repo: four repos of two on 3 by 2 fill all six cells",
                    Set(grid.assignWindows(fourRepos, in: area, repoFolders: []).filter { !$0.floats }
                        .map { [$0.bounds.left, $0.bounds.top] }).count, 6),
        expectEqual("window repo: four singles and a group of three on 3 by 2 float only the seventh window",
                    grid.assignWindows(mixed, in: area, repoFolders: []).filter(\.floats).count, 1),
        expectEqual("window repo: four singles and a group of three cover all six cells",
                    Set(grid.assignWindows(mixed, in: area, repoFolders: []).filter { !$0.floats }
                        .map { [$0.bounds.left, $0.bounds.top] }).count, 6),
        expectEqual("window repo: turned off, the position rule is used",
                    WindowGrid.resolved(groupByRepo: false).assignWindows(owner, in: area, repoFolders: folders),
                    WindowGrid.resolved(groupByRepo: false).assign(windows: owner, in: area)),
        expectEqual("window repo: a worktree path maps to its repo root",
                    RepoFolder.key(for: "/Users/x/agentic/.claude/worktrees/foo", folders: []), "/Users/x/agentic"),
        expectEqual("window repo: a worktree of a listed repo maps to the repo",
                    RepoFolder.key(for: "/Users/x/agentic/.claude/worktrees/foo", folders: ["/Users/x/agentic"]),
                    "/Users/x/agentic"),
        expectEqual("window repo: the longest listed folder wins",
                    RepoFolder.key(for: "/Users/x/agentic/sub/deep/file", folders: ["/Users/x/agentic", "/Users/x/agentic/sub"]),
                    "/Users/x/agentic/sub"),
        expectEqual("window repo: a folder name that is only a prefix does not match",
                    RepoFolder.key(for: "/Users/x/agent", folders: ["/Users/x/agentic"]), "/Users/x/agent"),
        expectEqual("window repo: a trailing slash is ignored",
                    RepoFolder.key(for: "/Users/x/bkf/", folders: ["/Users/x/bkf"]), "/Users/x/bkf"),
        expectEqual("window repo: an unlisted path is its own key",
                    RepoFolder.key(for: "/Users/x/bkf", folders: []), "/Users/x/bkf"),
        expectEqual("window repo: an empty path has no key", RepoFolder.key(for: "", folders: folders), nil),
        expectEqual("window repo: the listing parses paths with colons and commas",
                    ITermWindowScripts.parseWindowFrames("3\t0\t25\t589\t535\t/Users/x/a:b,c/d\n11\t-1896\t-74\t-1596\t126\t\n"),
                    [WindowFrame(windowID: 3, bounds: WindowBounds(left: 0, top: 25, right: 589, bottom: 535), path: "/Users/x/a:b,c/d"),
                     WindowFrame(windowID: 11, bounds: WindowBounds(left: -1896, top: -74, right: -1596, bottom: 126), path: "")]),
        expectEqual("window repo: a line with no path field has an empty path",
                    ITermWindowScripts.parseWindowFrames("4\t1\t2\t3\t4").first?.path, ""),
        expectEqual("window repo: malformed listing lines are skipped",
                    ITermWindowScripts.parseWindowFrames("x\t1\t2\t3\t4\n5\t1\t2\n").count, 0),
        expect("window repo script: the listing reads each window's path variable",
               ITermWindowScripts.listTmuxWindows().contains("\"path\""), "the path variable is not read"),
        expectEqual("window group: grouping is on by default", WindowGrid.default.groupByRepo, true),
        expectEqual("window group: a stored false stays off", WindowGrid.resolved(groupByRepo: false).groupByRepo, false),
        expectEqual("window group: nothing stored turns it on", WindowGrid.resolved().groupByRepo, true),
        expect("window repo script: the listing skips minimized windows",
               ITermWindowScripts.listTmuxWindows().contains("miniaturized of w is false"), "minimized windows are not skipped"),
        expect("window repo script: fields are split by a real tab character, not the iTerm tab class",
               ITermWindowScripts.listTmuxWindows().contains("set sep to character id 9")
                   && !ITermWindowScripts.listTmuxWindows().contains("& tab &"),
               "inside tell iTerm, tab names the tab class"),
    ]
}
