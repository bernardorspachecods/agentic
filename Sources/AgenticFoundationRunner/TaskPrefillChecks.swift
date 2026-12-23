import AgenticCore

func taskPrefillChecks() -> [Outcome] {
    let prefill = "  Read the docs first.\n"
    let opening = "Read the docs first.\n\n"
    return [
        expectEqual("task prefill: a blank description of a task opens a paragraph below the prefill",
                    TaskPrefill.description("", for: .start, prefill: prefill), opening),
        expectEqual("task prefill: a written description, such as a selection, goes below the prefill",
                    TaskPrefill.description("Fix it", for: .start, prefill: prefill), opening + "Fix it"),
        expectEqual("task prefill: a description that already has the prefill is kept",
                    TaskPrefill.description(opening + "Fix it", for: .start, prefill: prefill), opening + "Fix it"),
        expectEqual("task prefill: text on the prefill's own line does not repeat the prefill",
                    TaskPrefill.description("/mission Fix it", for: .start, prefill: "/mission "), "/mission Fix it"),
        expectEqual("task prefill: a longer word that starts like the prefill is not the prefill",
                    TaskPrefill.description("/missions fail", for: .start, prefill: "/mission "),
                    "/mission\n\n/missions fail"),
        expectEqual("task prefill: a blank setting adds nothing",
                    TaskPrefill.description("", for: .start, prefill: " \n"), ""),
        expectEqual("task prefill: a blank setting leaves a written description alone",
                    TaskPrefill.description("Fix it", for: .start, prefill: " \n"), "Fix it"),
        expectEqual("task prefill: another choice drops an untouched prefill",
                    TaskPrefill.description(opening, for: .note, prefill: prefill), ""),
        expectEqual("task prefill: another choice takes the prefill off and keeps what was written",
                    TaskPrefill.description(opening + "Fix it", for: .note, prefill: prefill), "Fix it"),
        expectEqual("task prefill: another choice keeps a description without the prefill",
                    TaskPrefill.description("Fix it", for: .note, prefill: prefill), "Fix it"),
        expectEqual("task prefill: an untouched prefill is no description",
                    TaskPrefill.written(opening, prefill: prefill), nil),
        expectEqual("task prefill: a blank description is none", TaskPrefill.written(" \n", prefill: ""), nil),
        expectEqual("task prefill: text after the prefill is a description with the prefill",
                    TaskPrefill.written(opening + "Fix it", prefill: prefill), opening + "Fix it"),
        expectEqual("task prefill: the name comes from what follows the prefill",
                    TaskTitle.fromSelection(TaskPrefill.nameSource(body: opening + "Fix it", prefill: prefill)), "Fix it"),
        expectEqual("task prefill: a prefill alone still names the task",
                    TaskPrefill.nameSource(body: opening, prefill: prefill), opening),
    ]
}
