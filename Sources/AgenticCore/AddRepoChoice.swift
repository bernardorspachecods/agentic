public enum AddRepoChoice {
    public static func defaultRepoID(draft: String?, remembered: String?, available: [String]) -> String? {
        for candidate in [draft, remembered] {
            if let candidate, available.contains(candidate) { return candidate }
        }
        return available.first
    }
}
