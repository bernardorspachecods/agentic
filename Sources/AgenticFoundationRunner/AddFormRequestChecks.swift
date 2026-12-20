import AgenticCore

func addFormRequestChecks() -> [Outcome] {
    let outside = Repo.canonicalPath("/Users/example/Outside")
    var withFolder = AddRepoSelection(repoID: "a")
    withFolder.pick(folder: "/Users/example/Outside", available: [])
    let open = AddFormSelection(choice: .start, repoSelection: withFolder)
    let plain = AddFormSelection(choice: .start, repoSelection: AddRepoSelection(repoID: "a"))
    let available = ["a", "b"]

    let switched = AddFormRequest(choice: .note, repoID: nil, serial: 1).applied(to: plain, available: available)
    let kept = AddFormRequest(choice: nil, repoID: nil, serial: 2).applied(to: open, available: available)
    let chosen = AddFormRequest(choice: .start, repoID: "b", serial: 3).applied(to: open, available: available)
    let unavailable = AddFormRequest(choice: .session, repoID: "x", serial: 4).applied(to: open, available: available)
    let folderKept = AddFormRequest(choice: .add, repoID: nil, serial: 5).applied(to: open, available: available)
    let repeated = AddFormRequest(choice: .add, repoID: "b", serial: 6)
    let once = repeated.applied(to: open, available: available)

    let text = AddFormRequest(choice: nil, repoID: nil, serial: 9, title: "New", body: "new")

    return [
        expectEqual("add form request: text goes after what the form holds", text.description(after: "typed"), "typed\n\nnew"),
        expectEqual("add form request: text fills a blank description", text.description(after: " "), "new"),
        expectEqual("add form request: a request with no text keeps the description",
                    AddFormRequest(choice: .add, repoID: nil, serial: 10).description(after: "typed"), "typed"),
        expectEqual("add form request: a typed title is kept", text.title(after: "typed"), "typed"),
        expectEqual("add form request: a blank title takes the request's", text.title(after: ""), "New"),
        expectEqual("add form request: a choice switches the form to it",
                    switched.choice, .note),
        expectEqual("add form request: a choice keeps the repo the form has",
                    switched.repoSelection.repoID, "a"),
        expectEqual("add form request: no choice keeps the choice the form has",
                    kept.choice, .start),
        expectEqual("add form request: no choice and no repo change nothing",
                    kept, open),
        expectEqual("add form request: a listed repo is chosen",
                    chosen.repoSelection.repoID, "b"),
        expectEqual("add form request: choosing a listed repo discards the folder outside the list",
                    chosen.repoSelection.otherFolder, nil),
        expectEqual("add form request: the chosen repo is the target of the requested choice",
                    chosen.repoSelection.target(for: .start), .listed("b")),
        expectEqual("add form request: a repo that is not available leaves no repo chosen",
                    unavailable.repoSelection.repoID, nil),
        expectEqual("add form request: a repo that is not available leaves no folder outside the list",
                    unavailable.repoSelection.otherFolder, nil),
        expect("add form request: a repo that is not available leaves no target for any choice",
               AddTaskChoice.allCases.allSatisfy { unavailable.repoSelection.target(for: $0) == nil }),
        expectEqual("add form request: a repo that is not available still switches the choice",
                    unavailable.choice, .session),
        expectEqual("add form request: no repo keeps the folder outside the list",
                    folderKept.repoSelection.otherFolder, outside),
        expectEqual("add form request: no repo keeps the listed repo under the folder",
                    folderKept.repoSelection.repoID, "a"),
        expectEqual("add form request: a repo request applies the same way twice",
                    repeated.applied(to: once, available: available), once),
        expectEqual("add form request: a repo request discards a folder for a choice that uses it",
                    once.repoSelection.target(for: .session), .listed("b")),
        expect("add form request: a request that repeats is a new one once its serial changes",
               AddFormRequest(choice: .add, repoID: "b", serial: 6) != AddFormRequest(choice: .add, repoID: "b", serial: 7)),
        expectEqual("add form request: a request with no repo and the form's own repo keeps the repo selection",
                    AddFormRequest(choice: .add, repoID: nil, serial: 8).applied(to: plain, available: available).repoSelection,
                    plain.repoSelection),
    ]
}
