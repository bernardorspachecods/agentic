import AgenticCore

/// The Board sidebar's rows. The sidebar shows them, and the View menu's Expand All and Collapse All read the repo
/// rows from the same definition, so the two never disagree.
extension BoardModel {
    /// The rows of the Board sidebar for the given collapsed repo ids.
    func sidebarRows(collapsed: Set<String>) -> [SidebarRow] {
        SidebarRows.board(repos: availableRepos, counts: repoCounts, collapsed: collapsed)
    }
}
