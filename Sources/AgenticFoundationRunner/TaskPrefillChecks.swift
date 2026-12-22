import AgenticCore

func taskPrefillChecks() -> [Outcome] {
    let prefill = "  Read the docs first.\n"
    let opening = "Read the docs first.\n\n"
    return [
        expectEqual("task prefill: a blank description of a task opens a paragraph below the prefill",
                    TaskPrefill.description("", for: .start, prefill: prefill), opening),
        expectEqual("task prefill: a written description is kept",
                    TaskPrefill.description("Fix it", for: .start, prefill: prefill), "Fix it"),
        expectEqual("task prefill: a blank setting adds nothing",
                    TaskPrefill.description("", for: .start, prefill: " \n"), ""),
        expectEqual("task prefill: another choice drops an untouched prefill",
                    TaskPrefill.description(opening, for: .note, prefill: prefill), ""),
        expectEqual("task prefill: another choice keeps an edited description",
                    TaskPrefill.description(opening + "Fix it", for: .note, prefill: prefill), opening + "Fix it"),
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
