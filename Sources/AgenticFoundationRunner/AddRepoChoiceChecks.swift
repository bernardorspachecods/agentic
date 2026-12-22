import Foundation
import AgenticCore

func addRepoChoiceChecks() -> [Outcome] {
    let available = ["a", "b", "c"]
    return [
        expectEqual("add repo choice: the draft's repo comes first",
                    AddRepoChoice.defaultRepoID(draft: "c", remembered: "a", available: available), "c"),
        expectEqual("add repo choice: the remembered repo comes second",
                    AddRepoChoice.defaultRepoID(draft: nil, remembered: "c", available: available), "c"),
        expectEqual("add repo choice: the first available repo is the fallback",
                    AddRepoChoice.defaultRepoID(draft: nil, remembered: nil, available: available), "a"),
        expectEqual("add repo choice: an unavailable draft is skipped",
                    AddRepoChoice.defaultRepoID(draft: "x", remembered: "b", available: available), "b"),
        expectEqual("add repo choice: an unavailable remembered repo is skipped",
                    AddRepoChoice.defaultRepoID(draft: nil, remembered: "x", available: available), "a"),
        expectEqual("add repo choice: no available repo gives nil",
                    AddRepoChoice.defaultRepoID(draft: "a", remembered: "c", available: []), nil),
        expectEqual("add repo choice: nothing chosen and nothing available gives nil",
                    AddRepoChoice.defaultRepoID(draft: nil, remembered: nil, available: []), nil),
    ]
}
