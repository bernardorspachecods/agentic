import AgenticCore
import Foundation
import Observation

/// Which repos are collapsed in the sidebar. One instance, created by `AgenticMain`, so the Notes and
/// Board sidebars share it: a repo open in one is open in the other. Remembered across launches.
/// Only collapsed repos are stored, so a repo seen for the first time is expanded.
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

    /// The chevron's action for a repo row: flips its expansion, or nil while it cannot change.
    func toggleAction(_ repo: RepoRow) -> (() -> Void)? {
        guard repo.canToggle else { return nil }
        return { [self] in setExpanded(repo.repoID, !repo.isExpanded) }
    }

    /// Opens or closes a repo. Stores the set only when it changed.
    func setExpanded(_ repoID: String, _ expanded: Bool) {
        let changed = expanded ? collapsed.remove(repoID) != nil : collapsed.insert(repoID).inserted
        guard changed else { return }
        defaults.set(collapsed.sorted(), forKey: SidebarKeys.collapsedRepos)
    }
}
