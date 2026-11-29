import AgenticCore

/// The Daily section's selection in the notes model. Daily is a row at the top of the Notes sidebar and
/// its document fills the detail column while it is selected; the editor and the file rules are `DailyModel`'s.
extension NotesModel {
    /// True while the sidebar shows the Daily row: the agentic repo's folder exists and no search is in progress.
    /// Search covers notes only, so a search hides the row.
    var dailySectionShown: Bool {
        hasDailyRepo && NoteRules.isBlank(query)
    }

    /// True while the Daily document is in the detail column: the owner chose it and its row is shown.
    var showsDaily: Bool {
        dailySelected && dailySectionShown
    }

    /// True while an editor fills the detail column, a note or Daily. The Format commands need one.
    var editorIsShown: Bool {
        showsDaily || selection != nil
    }

    /// Shows Daily. The open note is saved first, as any selection change does, then the note selection is
    /// cleared. A failed save leaves the note shown.
    func selectDaily() {
        guard dailySectionShown, !showsDaily else { return }
        select(nil)
        guard selection == nil else { return }
        dailySelected = true
    }

    /// Saves Daily's pending text and hides Daily. Returns false when the save failed; Daily then stays shown
    /// and the text stays in its editor.
    @discardableResult
    func leaveDaily() -> Bool {
        guard dailySelected else { return true }
        guard daily.flush() else { return false }
        dailySelected = false
        return true
    }

    /// A search that is not blank hides Daily, so its text is saved and the detail column shows the notes.
    func leaveDailyForSearch() {
        guard dailySelected, !NoteRules.isBlank(query) else { return }
        leaveDaily()
    }
}
