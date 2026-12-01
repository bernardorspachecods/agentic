import AgenticCore

extension NotesModel {
    var dailySectionShown: Bool {
        hasDailyRepo && NoteRules.isBlank(query)
    }

    var showsDaily: Bool {
        dailySelected && dailySectionShown
    }

    var editorIsShown: Bool {
        showsDaily || selection != nil
    }

    func selectDaily() {
        guard dailySectionShown, !showsDaily else { return }
        select(nil)
        guard selection == nil else { return }
        dailySelected = true
    }

    @discardableResult
    func leaveDaily() -> Bool {
        guard dailySelected else { return true }
        guard daily.flush() else { return false }
        dailySelected = false
        return true
    }

    func leaveDailyForSearch() {
        guard dailySelected, !NoteRules.isBlank(query) else { return }
        leaveDaily()
    }
}
