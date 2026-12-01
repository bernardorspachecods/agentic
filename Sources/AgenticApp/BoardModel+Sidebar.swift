import AgenticCore

extension BoardModel {
    func sidebarRows(collapsed: Set<String>) -> [SidebarRow] {
        SidebarRows.board(repos: availableRepos, counts: repoCounts, collapsed: collapsed)
    }
}
