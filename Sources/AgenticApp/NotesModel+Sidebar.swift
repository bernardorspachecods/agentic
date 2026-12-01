import AgenticCore

extension NotesModel {
    var isSearching: Bool {
        !NoteRules.isBlank(query)
    }

    func sidebarRows(collapsed: Set<String>) -> [SidebarRow] {
        SidebarRows.notes(sections: sections, collapsed: collapsed, searching: isSearching)
    }
}
