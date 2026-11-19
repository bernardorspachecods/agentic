import Foundation
import AgenticCore

/// `TaskLaunchOptions`: the model and the effort reach a shell line, so only the safe shape passes;
/// the reviewer is trimmed to one line and limited in length.
func taskLaunchOptionChecks() -> [Outcome] {
    func options(model: String = "opus", effort: String = "high", reviewer: String = "") throws -> TaskLaunchOptions {
        try TaskLaunchOptions(implementer: .claude, model: model, effort: effort, reviewer: reviewer)
    }
    var outcomes = [Outcome]()
    for model in ["opus", "gpt-5.1", "claude_3.5-sonnet", String(repeating: "a", count: 40)] {
        outcomes.append(expect("task launch options: model \(model.count) characters accepted",
                               (try? options(model: model)) != nil))
    }
    for model in ["a b", "a'b", "a;b", "", String(repeating: "a", count: 41), "$(id)", "a\nb"] {
        outcomes.append(expectError("task launch options: model refused: \(model.debugDescription)",
                                    TaskLaunchError.invalidModel(model)) { try options(model: model) })
    }
    for effort in ["high", "xhigh", "low.1"] {
        outcomes.append(expect("task launch options: effort \(effort) accepted", (try? options(effort: effort)) != nil))
    }
    for effort in ["hi gh", "hi'gh", "hi;gh", "", String(repeating: "e", count: 41)] {
        outcomes.append(expectError("task launch options: effort refused: \(effort.debugDescription)",
                                    TaskLaunchError.invalidEffort(effort)) { try options(effort: effort) })
    }
    outcomes.append(expectEqual("task launch options: reviewer is trimmed",
                                (try? options(reviewer: "  Ana  "))?.reviewer ?? "missing", "Ana"))
    outcomes.append(expectEqual("task launch options: newlines in the reviewer become spaces",
                                (try? options(reviewer: "Ana\nRev\r\nTwo"))?.reviewer ?? "missing", "Ana Rev Two"))
    outcomes.append(expectEqual("task launch options: an empty reviewer is allowed",
                                (try? options(reviewer: ""))?.reviewer ?? "missing", ""))
    outcomes.append(expectEqual("task launch options: a whitespace reviewer is empty",
                                (try? options(reviewer: "   \n "))?.reviewer ?? "missing", ""))
    outcomes.append(expect("task launch options: 80 characters accepted",
                           (try? options(reviewer: String(repeating: "r", count: 80))) != nil))
    outcomes.append(expectError("task launch options: 81 characters refused",
                                TaskLaunchError.reviewerTooLong) { try options(reviewer: String(repeating: "r", count: 81)) })
    outcomes.append(expectError("task launch options: 81 characters after trimming refused",
                                TaskLaunchError.reviewerTooLong) { try options(reviewer: " " + String(repeating: "r", count: 81) + " ") })
    return outcomes
}
