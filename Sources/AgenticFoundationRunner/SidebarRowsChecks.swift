import Foundation
import AgenticCore

private func sidebarRepo(_ id: String, _ name: String) -> Repo {
    Repo(id: id, name: name, path: "/nonexistent/\(id)")
}

private func sidebarNote(_ id: String, _ title: String) -> NoteSummary {
    NoteSummary(id: id, title: title, modified: Date(timeIntervalSince1970: 0))
}

private func rowNames(_ rows: [SidebarRow]) -> [String] {
    rows.map { row in
        switch row.id {
        case .repo(let id): return "repo:" + id
        case .note(let key): return "note:" + key.repoID + "/" + key.noteID
        }
    }
}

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
                                rowNames(SidebarRows.notes(sections: sections, collapsed: [])),
                                ["repo:beta", "note:beta/notes", "note:beta/notes2",
                                 "repo:alpha", "note:alpha/notes",
                                 "repo:empty"]))
    outcomes.append(expectEqual("notes rows: a collapsed repo lists no notes",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: ["beta"])),
                                ["repo:beta", "repo:alpha", "note:alpha/notes", "repo:empty"]))
    outcomes.append(expectEqual("notes rows: every repo collapsed leaves one row each",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: ["beta", "alpha", "empty"])),
                                ["repo:beta", "repo:alpha", "repo:empty"]))
    outcomes.append(expectEqual("notes rows: a repo with no notes has no child rows",
                                rowNames(SidebarRows.notes(sections: sections, collapsed: [])).last,
                                "repo:empty"))
    outcomes.append(expectEqual("notes rows: a repo with no notes has no chevron and cannot toggle",
                                SidebarRows.notes(sections: sections, collapsed: []).last,
                                .repo(RepoRow(repoID: "empty", name: "Empty", count: 0,
                                              isExpanded: true, hasChildren: false, canToggle: false))))

    let rows = SidebarRows.notes(sections: sections, collapsed: ["alpha"])
    outcomes.append(expectEqual("notes rows: a repo row carries its name and its note count",
                                rows.first, .repo(RepoRow(repoID: "beta", name: "Beta", count: 2, isExpanded: true,
                                                          hasChildren: true, canToggle: true))))
    outcomes.append(expectEqual("notes rows: a collapsed repo row reads as collapsed and can toggle",
                                rows.first { $0.id == .repo("alpha") },
                                .repo(RepoRow(repoID: "alpha", name: "Alpha", count: 1, isExpanded: false,
                                              hasChildren: true, canToggle: true))))
    outcomes.append(expectEqual("notes rows: a note row carries its title",
                                rows.first { $0.id == .note(NoteKey(repoID: "beta", noteID: "notes2")) },
                                .note(NoteKey(repoID: "beta", noteID: "notes2"), title: "Beta two")))

    let sameName = [
        RepoSection(repo: alpha, notes: [sidebarNote("notes", "A"), sidebarNote("notes2", "B")]),
        RepoSection(repo: beta, notes: [sidebarNote("notes", "C")]),
    ]
    let sameNameIDs = rowNames(SidebarRows.notes(sections: sameName, collapsed: []))
    outcomes.append(expectEqual("notes rows: the same note name in two repos gives a row in each",
                                sameNameIDs,
                                ["repo:alpha", "note:alpha/notes", "note:alpha/notes2",
                                 "repo:beta", "note:beta/notes"]))
    outcomes.append(expect("notes rows: ids are unique across the whole list",
                           Set(sameNameIDs).count == sameNameIDs.count))
    let allIDs = rowNames(SidebarRows.notes(sections: sections, collapsed: []))
    outcomes.append(expect("notes rows: ids are unique with every repo expanded",
                           Set(allIDs).count == allIDs.count))
    outcomes.append(expectEqual("notes rows: no sections give no rows",
                                SidebarRows.notes(sections: [], collapsed: []), []))

    return outcomes
}
