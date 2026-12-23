import AgenticCore

func windowGridRepoChecks() -> [Outcome] {
    let folders = ["/Users/x/agentic", "/Users/x/bkf", "/Users/x/desmor-hub"]
    return [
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
        expect("window repo script: the lookup reads each window's path variable",
               ITermWindowScripts.lookupWindows([1]).contains("\"path\""), "the path variable is not read"),
    ]
}
