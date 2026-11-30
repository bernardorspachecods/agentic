import Foundation
import AgenticCore

private func keyRepo(_ id: String, _ name: String) -> Repo {
    Repo(id: id, name: name, path: "/nonexistent/\(id)")
}

private func keyNote(_ id: String, _ title: String) -> NoteSummary {
    NoteSummary(id: id, title: title, modified: Date(timeIntervalSince1970: 0))
}

/// A repo row for a hand-built list: the two flags the rule reads are the ones given.
private func keyRow(_ id: String, expanded: Bool, canToggle: Bool) -> SidebarRow {
    .repo(RepoRow(repoID: id, name: id, count: 1, isExpanded: expanded, hasChildren: canToggle, canToggle: canToggle))
}

/// `SidebarKeyRule`: which repos a Left or Right press changes (one repo, selected) and which Expand All or
/// Collapse All changes (every repo), from the rows the sidebars build.
func sidebarKeyRuleChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let alpha = keyRepo("alpha", "Alpha")
    let beta = keyRepo("beta", "Beta")
    let empty = keyRepo("empty", "Empty")
    let sections = [
        RepoSection(repo: alpha, notes: [keyNote("notes", "Alpha one")]),
        RepoSection(repo: beta, notes: [keyNote("notes", "Beta one")]),
        RepoSection(repo: empty, notes: []),
    ]
    let collapsedAlpha = SidebarRows.notes(sections: sections, collapsed: ["alpha"], searching: false)
    let open = SidebarKeyRule.Direction.open
    let close = SidebarKeyRule.Direction.close

    outcomes.append(expectEqual("sidebar key: right opens the selected collapsed repo",
                                SidebarKeyRule.repoIDs(selected: "alpha", direction: open, rows: collapsedAlpha), ["alpha"]))
    outcomes.append(expectEqual("sidebar key: left closes the selected open repo",
                                SidebarKeyRule.repoIDs(selected: "beta", direction: close, rows: collapsedAlpha), ["beta"]))
    outcomes.append(expectEqual("sidebar key: right on an open repo changes nothing",
                                SidebarKeyRule.repoIDs(selected: "beta", direction: open, rows: collapsedAlpha), []))
    outcomes.append(expectEqual("sidebar key: left on a collapsed repo changes nothing",
                                SidebarKeyRule.repoIDs(selected: "alpha", direction: close, rows: collapsedAlpha), []))
    outcomes.append(expectEqual("sidebar key: no selection changes nothing in either direction",
                                [open, close].map { SidebarKeyRule.repoIDs(selected: nil, direction: $0, rows: collapsedAlpha) },
                                [[], []]))
    outcomes.append(expectEqual("sidebar key: an unknown repo changes nothing",
                                SidebarKeyRule.repoIDs(selected: "gone", direction: open, rows: collapsedAlpha), []))
    outcomes.append(expectEqual("sidebar key: a repo with no child row has no chevron and changes nothing",
                                [open, close].map { SidebarKeyRule.repoIDs(selected: "empty", direction: $0, rows: collapsedAlpha) },
                                [[], []]))

    let searching = SidebarRows.notes(sections: sections, collapsed: ["alpha"], searching: true)
    outcomes.append(expectEqual("sidebar key: a search holds every repo open, so left and right change nothing",
                                [open, close].map { SidebarKeyRule.repoIDs(selected: "alpha", direction: $0, rows: searching) },
                                [[], []]))
    outcomes.append(expectEqual("sidebar key: a search holds every repo open for Expand All too",
                                SidebarKeyRule.allRepoIDs(direction: open, rows: searching), []))

    let mixed = [
        keyRow("a", expanded: false, canToggle: true),
        keyRow("b", expanded: true, canToggle: true),
        keyRow("c", expanded: false, canToggle: false),
        keyRow("d", expanded: true, canToggle: true),
        keyRow("e", expanded: false, canToggle: true),
    ]
    outcomes.append(expectEqual("sidebar key: Expand All opens only the collapsed repos that can toggle, in row order",
                                SidebarKeyRule.allRepoIDs(direction: open, rows: mixed), ["a", "e"]))
    outcomes.append(expectEqual("sidebar key: Collapse All closes only the open repos that can toggle, in row order",
                                SidebarKeyRule.allRepoIDs(direction: close, rows: mixed), ["b", "d"]))
    outcomes.append(expectEqual("sidebar key: Expand All and Collapse All skip rows without a chevron",
                                SidebarKeyRule.allRepoIDs(direction: close, rows: [keyRow("c", expanded: true, canToggle: false)]), []))
    outcomes.append(expectEqual("sidebar key: Expand All on a list with every repo open changes nothing",
                                SidebarKeyRule.allRepoIDs(direction: open, rows: [keyRow("b", expanded: true, canToggle: true)]), []))
    outcomes.append(expectEqual("sidebar key: Expand All with no repo rows changes nothing",
                                SidebarKeyRule.allRepoIDs(direction: open, rows: []), []))

    let boardRows = SidebarRows.board(repos: [alpha, beta, empty],
                                      counts: ["alpha": RepoCount(todo: 1, working: 0), "beta": RepoCount(todo: 0, working: 0)],
                                      collapsed: ["alpha"])
    outcomes.append(expectEqual("sidebar key: a Board repo with cards opens and closes like a Notes repo",
                                [SidebarKeyRule.repoIDs(selected: "alpha", direction: open, rows: boardRows),
                                 SidebarKeyRule.repoIDs(selected: "alpha", direction: close, rows: boardRows)],
                                [["alpha"], []]))
    outcomes.append(expectEqual("sidebar key: a Board repo with no cards is left out of Expand All",
                                SidebarKeyRule.allRepoIDs(direction: open, rows: boardRows), ["alpha"]))
    return outcomes
}
