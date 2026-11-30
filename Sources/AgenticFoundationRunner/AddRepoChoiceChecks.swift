import Foundation
import AgenticCore

/// `AddRepoChoice`: the repo the "New To-do" form opens on, in the order draft, board filter, remembered repo,
/// first available; a candidate that is not available is skipped.
func addRepoChoiceChecks() -> [Outcome] {
    let available = ["a", "b", "c"]
    return [
        expectEqual("add repo choice: the draft's repo comes first",
                    AddRepoChoice.defaultRepoID(draft: "c", selected: "b", remembered: "a", available: available), "c"),
        expectEqual("add repo choice: the board's filter comes second",
                    AddRepoChoice.defaultRepoID(draft: nil, selected: "b", remembered: "a", available: available), "b"),
        expectEqual("add repo choice: the remembered repo comes third",
                    AddRepoChoice.defaultRepoID(draft: nil, selected: nil, remembered: "c", available: available), "c"),
        expectEqual("add repo choice: the first available repo is the fallback",
                    AddRepoChoice.defaultRepoID(draft: nil, selected: nil, remembered: nil, available: available), "a"),
        expectEqual("add repo choice: an unavailable draft is skipped",
                    AddRepoChoice.defaultRepoID(draft: "x", selected: "b", remembered: "a", available: available), "b"),
        expectEqual("add repo choice: an unavailable board filter is skipped",
                    AddRepoChoice.defaultRepoID(draft: nil, selected: "x", remembered: "c", available: available), "c"),
        expectEqual("add repo choice: an unavailable remembered repo is skipped",
                    AddRepoChoice.defaultRepoID(draft: nil, selected: nil, remembered: "x", available: available), "a"),
        expectEqual("add repo choice: unavailable draft and filter fall to the remembered repo",
                    AddRepoChoice.defaultRepoID(draft: "x", selected: "x", remembered: "c", available: available), "c"),
        expectEqual("add repo choice: no available repo gives nil",
                    AddRepoChoice.defaultRepoID(draft: "a", selected: "b", remembered: "c", available: []), nil),
        expectEqual("add repo choice: nothing chosen and nothing available gives nil",
                    AddRepoChoice.defaultRepoID(draft: nil, selected: nil, remembered: nil, available: []), nil),
    ]
}
