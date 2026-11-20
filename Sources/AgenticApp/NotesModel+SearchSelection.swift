import AgenticCore

extension NotesModel {
    /// Applies the search selection rule after the query changed. A search that matches exactly one note
    /// selects it, as the owner would; clearing the search returns to the selection the search began with,
    /// unless the owner picked another note during the search. The change goes through `select`, so pending
    /// text is saved first, as for any selection change.
    func applySearchSelection() {
        let decision = SearchSelection.decide(
            matches: orderedKeys,
            queryIsBlank: NoteRules.isBlank(query),
            current: selection,
            currentIsAuto: selection != nil && autoSelectedKey == selection,
            saved: searchSaved,
            savedExists: searchSaved?.key.map { orderedKeys.contains($0) } ?? false
        )
        searchSaved = decision.saved
        switch decision.change {
        case .keep:
            autoSelectedKey = decision.autoSelected ? selection : nil
        case .select(let key):
            select(key)
            autoSelectedKey = decision.autoSelected && selection == key ? key : nil
        }
    }
}
