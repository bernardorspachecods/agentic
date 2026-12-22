import AgenticCore

func addPanelNoteChecks() -> [Outcome] {
    [
        expectEqual("panel note: the panel needs text to create a note",
                    AddPresentation.quick.canSubmitNote(hasRepository: true, text: " \n\t"), false),
        expectEqual("panel note: the panel creates a note with text",
                    AddPresentation.quick.canSubmitNote(hasRepository: true, text: "a"), true),
        expectEqual("panel note: the panel needs a repository",
                    AddPresentation.quick.canSubmitNote(hasRepository: false, text: "a"), false),
        expectEqual("panel note: no note is created when the form is not shown",
                    AddPresentation.none.canSubmitNote(hasRepository: true, text: "a"), false),
        expectEqual("panel note: the panel always shows the description under Note",
                    AddPresentation.quick.showsNoteDescription, true),
        expectEqual("panel note: no description shows when the form is not shown",
                    AddPresentation.none.showsNoteDescription, false),
    ]
}
