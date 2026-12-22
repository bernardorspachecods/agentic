import AgenticCore

func addPanelNoteChecks() -> [Outcome] {
    [
        expectEqual("panel note: the panel needs text to create a note",
                    AddFormRules.canSubmitNote(isOpen: true, hasRepository: true, text: " \n\t"), false),
        expectEqual("panel note: the panel creates a note with text",
                    AddFormRules.canSubmitNote(isOpen: true, hasRepository: true, text: "a"), true),
        expectEqual("panel note: the panel needs a repository",
                    AddFormRules.canSubmitNote(isOpen: true, hasRepository: false, text: "a"), false),
        expectEqual("panel note: no note is created when the form is not shown",
                    AddFormRules.canSubmitNote(isOpen: false, hasRepository: true, text: "a"), false),
    ]
}
