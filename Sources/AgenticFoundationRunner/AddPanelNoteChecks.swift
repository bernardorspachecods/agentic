import AgenticCore

func addPanelNoteChecks() -> [Outcome] {
    [
        expectEqual("panel note: the panel needs text to create a note",
                    AddPresentation.quick.canSubmitNote(hasRepository: true, text: " \n\t"), false),
        expectEqual("panel note: the panel creates a note with text",
                    AddPresentation.quick.canSubmitNote(hasRepository: true, text: "a"), true),
        expectEqual("panel note: the panel needs a repository",
                    AddPresentation.quick.canSubmitNote(hasRepository: false, text: "a"), false),
        expectEqual("panel note: the sheet creates a blank note",
                    AddPresentation.window.canSubmitNote(hasRepository: true, text: ""), true),
        expectEqual("panel note: the sheet needs a repository",
                    AddPresentation.window.canSubmitNote(hasRepository: false, text: ""), false),
        expectEqual("panel note: no note is created when the form is not shown",
                    AddPresentation.none.canSubmitNote(hasRepository: true, text: "a"), false),
        expectEqual("panel note: the panel always shows the description under Note",
                    AddPresentation.quick.showsNoteDescription(kept: false), true),
        expectEqual("panel note: the sheet hides the description under Note until it is kept",
                    AddPresentation.window.showsNoteDescription(kept: false), false),
        expectEqual("panel note: the sheet shows a kept description under Note",
                    AddPresentation.window.showsNoteDescription(kept: true), true),
        expectEqual("panel note: no description shows when the form is not shown",
                    AddPresentation.none.showsNoteDescription(kept: true), false),
    ]
}
