import Foundation
import AgenticCore

private func sidebarRepo(_ id: String, _ name: String) -> Repo {
    Repo(id: id, name: name, path: "/nonexistent/\(id)")
}

private func sidebarNote(_ id: String, _ title: String) -> NoteSummary {
    NoteSummary(id: id, title: title, modified: Date(timeIntervalSince1970: 0))
}

/// The ids of the rows, in order, as strings: "repo:<id>", "note:<repo>/<note>" or "column:<repo>/<status>".
private func rowNames(_ rows: [SidebarRow]) -> [String] {
    rows.map { row in
        switch row.id {
        case .repo(let id): return "repo:" + id
        case .note(let key): return "note:" + key.documentID
        case .column(let repoID, let status): return "column:" + repoID + "/" + status.rawValue
        }
    }
}

/// The flat rows of the Notes and Board sidebars (`SidebarRows`): order, expansion, search, identity.
func sidebarRowsChecks() -> [Outcome] {
    var outcomes = [Outcome]()
    let alpha = sidebarRepo("alpha", "Alpha")
    let beta = sidebarRepo("beta", "Beta")
    let empty = sidebarRepo("empty", "Empty")
    let sections = [
        RepoSection(repo: beta, notes: [sidebarNote("notes", "Beta one"), sidebarNote("notes2", "Beta two")]),
        RepoSection(repo: alpha, notes: [sidebarNote("notes", "Alpha one")]),
        RepoSection(repo: empty, notes: []),
    ]

    outcomes.append(expectEqual("notes rows: sections keep their order, a repo row then its notes",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: [], searching: false)),
                                ["repo:beta", "note:beta/notes", "note:beta/notes2",
                                 "repo:alpha", "note:alpha/notes",
                                 "repo:empty"]))
    outcomes.append(expectEqual("notes rows: a collapsed repo lists no notes",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: ["beta"], searching: false)),
                                ["repo:beta", "repo:alpha", "note:alpha/notes", "repo:empty"]))
    outcomes.append(expectEqual("notes rows: every repo collapsed leaves one row each",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: ["beta", "alpha", "empty"], searching: false)),
                                ["repo:beta", "repo:alpha", "repo:empty"]))
    outcomes.append(expectEqual("notes rows: a search forces every repo open, whatever is collapsed",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: ["beta", "alpha"], searching: true)),
                                ["repo:beta", "note:beta/notes", "note:beta/notes2",
                                 "repo:alpha", "note:alpha/notes",
                                 "repo:empty"]))
    outcomes.append(expectEqual("notes rows: a repo with no notes has no child rows",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: [], searching: false)).last,
                                "repo:empty"))

    let rows = SidebarRows.notes(sections: sections, collapsed: ["alpha"], searching: false)
    outcomes.append(expectEqual("notes rows: a repo row carries its name and its note count",
                                rows.first, .repo(RepoRow(repoID: "beta", name: "Beta", count: 2,
                                                          needsAttention: false, isExpanded: true, canToggle: true))))
    outcomes.append(expectEqual("notes rows: a collapsed repo row reads as collapsed and can toggle",
                                rows.first { $0.id == .repo("alpha") },
                                .repo(RepoRow(repoID: "alpha", name: "Alpha", count: 1,
                                              needsAttention: false, isExpanded: false, canToggle: true))))
    let searching = SidebarRows.notes(sections: sections, collapsed: ["alpha"], searching: true)
    outcomes.append(expectEqual("notes rows: a search row is expanded and cannot toggle",
                                searching.first { $0.id == .repo("alpha") },
                                .repo(RepoRow(repoID: "alpha", name: "Alpha", count: 1,
                                              needsAttention: false, isExpanded: true, canToggle: false))))
    outcomes.append(expectEqual("notes rows: a note row carries its title",
                                rows.first { $0.id == .note(NoteKey(repoID: "beta", noteID: "notes2")) },
                                .note(NoteKey(repoID: "beta", noteID: "notes2"), title: "Beta two")))

    let sameName = [
        RepoSection(repo: alpha, notes: [sidebarNote("notes", "A"), sidebarNote("notes2", "B")]),
        RepoSection(repo: beta, notes: [sidebarNote("notes", "C")]),
    ]
    let sameNameIDs = rowNames(SidebarRows.notes(sections: sameName, collapsed: [], searching: false))
    outcomes.append(expectEqual("notes rows: the same note name in two repos gives a row in each",
                                sameNameIDs,
                                ["repo:alpha", "note:alpha/notes", "note:alpha/notes2",
                                 "repo:beta", "note:beta/notes"]))
    outcomes.append(expect("notes rows: ids are unique across the whole list",
                           Set(sameNameIDs).count == sameNameIDs.count))
    let allIDs = rowNames(SidebarRows.notes(sections: sections, collapsed: [], searching: false))
    outcomes.append(expect("notes rows: ids are unique with every repo expanded",
                           Set(allIDs).count == allIDs.count))
    outcomes.append(expectEqual("notes rows: no sections give no rows",
                                SidebarRows.notes(sections: [], collapsed: [], searching: true), []))

    let repos = [alpha, beta, empty]
    let counts: [String: RepoCount] = [
        "alpha": RepoCount(todo: 1, working: 1, review: 1),
        "beta": RepoCount(todo: 2, working: 0, review: 0),
    ]
    outcomes.append(expectEqual("board rows: repos keep their order, each repo row then its columns",
                                rowNames(SidebarRows.board(repos: repos, counts: counts, collapsed: [])),
                                ["repo:alpha", "column:alpha/todo", "column:alpha/working", "column:alpha/review",
                                 "repo:beta", "column:beta/todo", "column:beta/working", "column:beta/review",
                                 "repo:empty", "column:empty/todo", "column:empty/working", "column:empty/review"]))
    outcomes.append(expectEqual("board rows: a collapsed repo lists no columns",
                                rowNames(SidebarRows.board(repos: repos, counts: counts, collapsed: ["alpha", "empty"])),
                                ["repo:alpha", "repo:beta", "column:beta/todo", "column:beta/working", "column:beta/review",
                                 "repo:empty"]))
    let boardRows = SidebarRows.board(repos: repos, counts: counts, collapsed: [])
    outcomes.append(expectEqual("board rows: a repo row counts its open cards and flags To be merged",
                                boardRows.first { $0.id == .repo("alpha") },
                                .repo(RepoRow(repoID: "alpha", name: "Alpha", count: 3,
                                              needsAttention: true, isExpanded: true, canToggle: true))))
    outcomes.append(expectEqual("board rows: a column row carries its count",
                                boardRows.first { $0.id == .column(repoID: "beta", status: .todo) },
                                .column(repoID: "beta", status: .todo, count: 2, needsAttention: false)))
    outcomes.append(expectEqual("board rows: To be merged is flagged only with a card in it",
                                boardRows.first { $0.id == .column(repoID: "alpha", status: .review) },
                                .column(repoID: "alpha", status: .review, count: 1, needsAttention: true)))
    outcomes.append(expectEqual("board rows: a repo with no card reads as empty",
                                boardRows.first { $0.id == .repo("empty") },
                                .repo(RepoRow(repoID: "empty", name: "Empty", count: 0,
                                              needsAttention: false, isExpanded: true, canToggle: true))))
    outcomes.append(expectEqual("board rows: a collapsed repo row still shows its count",
                                SidebarRows.board(repos: [alpha], counts: counts, collapsed: ["alpha"]).first,
                                .repo(RepoRow(repoID: "alpha", name: "Alpha", count: 3,
                                              needsAttention: true, isExpanded: false, canToggle: true))))
    let boardIDs = rowNames(boardRows)
    outcomes.append(expect("board rows: ids are unique across repos and columns",
                           Set(boardIDs).count == boardIDs.count))
    outcomes.append(expectEqual("board rows: no repos give no rows",
                                SidebarRows.board(repos: [], counts: counts, collapsed: []), []))
    return outcomes
}
