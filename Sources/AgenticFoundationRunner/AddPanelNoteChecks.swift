import AgenticCore

/// The panel's Note: Create needs a repository and text there, while the sheet's needs a repository only. The description
/// shows under Note on the panel always, and on the sheet once it was kept.
func addPanelNoteChecks() -> [Outcome] {
    [
        expectEqual("panel note: the panel needs text to create a note",
                    AddPresentation.panel.canSubmitNote(hasRepository: true, text: " \n\t"), false),
        expectEqual("panel note: the panel creates a note with text",
                    AddPresentation.panel.canSubmitNote(hasRepository: true, text: "a"), true),
        expectEqual("panel note: the panel needs a repository",
                    AddPresentation.panel.canSubmitNote(hasRepository: false, text: "a"), false),
        expectEqual("panel note: the sheet creates a blank note",
                    AddPresentation.sheet.canSubmitNote(hasRepository: true, text: ""), true),
        expectEqual("panel note: the sheet needs a repository",
                    AddPresentation.sheet.canSubmitNote(hasRepository: false, text: ""), false),
        expectEqual("panel note: no note is created when the form is not shown",
                    AddPresentation.none.canSubmitNote(hasRepository: true, text: "a"), false),
        expectEqual("panel note: the panel always shows the description under Note",
                    AddPresentation.panel.showsNoteDescription(kept: false), true),
        expectEqual("panel note: the sheet hides the description under Note until it is kept",
                    AddPresentation.sheet.showsNoteDescription(kept: false), false),
        expectEqual("panel note: the sheet shows a kept description under Note",
                    AddPresentation.sheet.showsNoteDescription(kept: true), true),
        expectEqual("panel note: no description shows when the form is not shown",
                    AddPresentation.none.showsNoteDescription(kept: true), false),
    ]
}
