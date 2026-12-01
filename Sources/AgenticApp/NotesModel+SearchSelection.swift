import AgenticCore

extension NotesModel {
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
