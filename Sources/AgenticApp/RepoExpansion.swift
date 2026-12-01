import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class RepoExpansion {
    private(set) var collapsed: Set<String>
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        collapsed = Set(defaults.stringArray(forKey: SidebarKeys.collapsedRepos) ?? [])
    }

    func isExpanded(_ repoID: String) -> Bool {
        !collapsed.contains(repoID)
    }

    func toggleAction(_ repo: RepoRow) -> (() -> Void)? {
        guard repo.canToggle else { return nil }
        return { [self] in setExpanded(repo.repoID, !repo.isExpanded) }
    }

    func setExpanded(_ repoID: String, _ expanded: Bool) {
        let changed = expanded ? collapsed.remove(repoID) != nil : collapsed.insert(repoID).inserted
        guard changed else { return }
        defaults.set(collapsed.sorted(), forKey: SidebarKeys.collapsedRepos)
    }
}
