import Foundation
import AgenticCore

/// `RoleChoice` and `TaskLaunchOptions`: the model and the effort reach a shell line, so only the safe shape
/// passes; the other role and the `--reviewer` text follow from the session role.
func taskLaunchOptionChecks() -> [Outcome] {
    func choice(model: String = "opus", effort: String = "high", agent: TaskImplementer = .claude) throws -> RoleChoice {
        try RoleChoice(agent: agent, model: model, effort: effort)
    }
    var outcomes = [Outcome]()
    for model in ["opus", "gpt-5.1", "claude_3.5-sonnet", String(repeating: "a", count: 40)] {
        outcomes.append(expect("task launch options: model \(model.count) characters accepted",
                               (try? choice(model: model)) != nil))
    }
    for model in ["a b", "a'b", "a;b", "", String(repeating: "a", count: 41), "$(id)", "a\nb"] {
        outcomes.append(expectError("task launch options: model refused: \(model.debugDescription)",
                                    TaskLaunchError.invalidModel(model)) { try choice(model: model) })
    }
    for effort in ["high", "xhigh", "low.1"] {
        outcomes.append(expect("task launch options: effort \(effort) accepted", (try? choice(effort: effort)) != nil))
    }
    for effort in ["hi gh", "hi'gh", "hi;gh", "", String(repeating: "e", count: 41)] {
        outcomes.append(expectError("task launch options: effort refused: \(effort.debugDescription)",
                                    TaskLaunchError.invalidEffort(effort)) { try choice(effort: effort) })
    }
    outcomes.append(expectEqual("task launch options: a choice's summary names agent, model and effort",
                                (try? choice(model: "gpt-6-luna", effort: "xhigh", agent: .codex))?.summary ?? "missing",
                                "Codex gpt-6-luna (xhigh)"))
    outcomes.append(expectEqual("task launch options: the session role's other role",
                                [SessionRole.implementer.other, SessionRole.reviewer.other],
                                [SessionRole.reviewer, SessionRole.implementer]))

    // Known-valid literals: the choices of the sheet's defaults.
    let session = try! choice()
    let codex = try! choice(model: "gpt-6-luna", agent: .codex)
    let implementing = TaskLaunchOptions(mode: .free, sessionRole: .implementer, session: session, other: codex)
    let reviewing = TaskLaunchOptions(mode: .talk, sessionRole: .reviewer, session: session, other: codex)
    let alone = TaskLaunchOptions(mode: .implement, sessionRole: .reviewer, session: session, other: nil)
    outcomes.append(expectEqual("task launch options: an implementing session's reviewer line is the other model",
                                implementing.reviewerLine, "Codex gpt-6-luna (high)"))
    outcomes.append(expectEqual("task launch options: a reviewing session's reviewer line is This session",
                                reviewing.reviewerLine, "This session"))
    outcomes.append(expectEqual("task launch options: no other model means no reviewer line",
                                alone.reviewerLine, nil))
    outcomes.append(expectEqual("task launch options: the mode and the session are kept",
                                [reviewing.mode.rawValue, reviewing.sessionRole.rawValue, reviewing.session.agent.rawValue],
                                ["talk", "reviewer", "claude"]))
    return outcomes
}
