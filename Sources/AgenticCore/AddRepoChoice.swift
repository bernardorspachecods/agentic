public enum AddRepoChoice {
    public static func defaultRepoID(draft: String?, selected: String?, remembered: String?, available: [String]) -> String? {
        for candidate in [draft, selected, remembered] {
            if let candidate, available.contains(candidate) { return candidate }
        }
        return available.first
    }
}
