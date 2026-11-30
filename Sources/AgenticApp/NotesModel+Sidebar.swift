import AgenticCore

/// The Notes sidebar's rows. The sidebar shows them, and the View menu's Expand All and Collapse All read the repo
/// rows from the same definition, so the two never disagree.
extension NotesModel {
    /// True while the search is not blank: every repo then shows expanded, and the expansion is not changed.
    var isSearching: Bool {
        !NoteRules.isBlank(query)
    }

    /// The rows of the Notes sidebar for the given collapsed repo ids.
    func sidebarRows(collapsed: Set<String>) -> [SidebarRow] {
        SidebarRows.notes(sections: sections, collapsed: collapsed, searching: isSearching)
    }
}
