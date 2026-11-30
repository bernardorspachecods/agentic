/// Which repo the "New To-do" form opens on. The one rule for the sheet and the panel: the first of the draft's repo,
/// the board's filter and the repo last used to add or start a to-do that is available; else the first available repo.
public enum AddRepoChoice {
    /// The repo ID the form opens on, nil when no repo is available. `available` lists the available repo IDs in
    /// list order; a candidate that is not in it (a missing folder, a removed repo) is skipped.
    public static func defaultRepoID(draft: String?, selected: String?, remembered: String?, available: [String]) -> String? {
        for candidate in [draft, selected, remembered] {
            if let candidate, available.contains(candidate) { return candidate }
        }
        return available.first
    }
}
