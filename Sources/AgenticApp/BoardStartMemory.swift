import AgenticCore
import Foundation

/// Which model of the pair a choice is for: the session, or the other one.
enum StartSlot: String, CaseIterable {
    case session
    case other
}

/// One model as the sheet shows it: its agent, model and effort. `choice()` checks the safe shape.
struct RoleSlot: Equatable {
    var agent: TaskImplementer
    var model: String
    var effort: String

    func choice() throws -> RoleChoice {
        try RoleChoice(agent: agent, model: model, effort: effort)
    }
}

/// What the Start Task sheet shows: the mode, the session's role, the session's model, and the other
/// model, which is used only when `independent` is on.
struct BoardStartValues: Equatable {
    var mode: TaskMode = .free
    var sessionRole: SessionRole = .implementer
    var session: RoleSlot
    var independent: Bool
    var other: RoleSlot
    var remoteControl = true
    /// The Add To-do sheet's "Remove selected text from note" toggle. Only that sheet shows it, for a Start with a selection.
    var removesSelection = true

    /// The launch options these values make; throws the refusal of `RoleChoice`.
    func launchOptions() throws -> TaskLaunchOptions {
        TaskLaunchOptions(
            mode: mode, sessionRole: sessionRole, session: try session.choice(),
            other: independent ? try other.choice() : nil, remoteControl: remoteControl
        )
    }
}

/// The Start Task sheet's choices and their memory in user defaults: the last mode, session role and
/// independence, the last agent of each slot, and for each slot and agent the last model and effort.
/// Written only when a start is accepted, so a refused start changes nothing.
enum BoardStartMemory {
    static let defaultEffort = "high"

    /// The choice the Add To-do sheet opens on: the one used last, Start the first time.
    static func addChoice(_ defaults: UserDefaults = .standard) -> AddTaskChoice {
        defaults.string(forKey: StartTaskKeys.addChoice).flatMap(AddTaskChoice.init(rawValue:)) ?? .start
    }

    /// Remembers the choice with which the owner added or started a to-do. Note is not remembered (`isRemembered`).
    static func rememberAddChoice(_ choice: AddTaskChoice, _ defaults: UserDefaults = .standard) {
        guard choice.isRemembered else { return }
        defaults.set(choice.rawValue, forKey: StartTaskKeys.addChoice)
    }

    /// Remembers the "Remove selected text from note" value of a started to-do. Called only when the toggle was shown.
    static func rememberRemoveSelection(_ removes: Bool, _ defaults: UserDefaults = .standard) {
        defaults.set(removes, forKey: StartTaskKeys.removeSelection)
    }

    /// The repo the last to-do added or started through the Add To-do sheet was created in; nil when none was.
    static func addRepoID(_ defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: StartTaskKeys.addRepo)
    }

    /// Remembers the repo a to-do was created in through the Add To-do sheet. Called only after the creation succeeded.
    static func rememberAddRepo(_ repoID: String, _ defaults: UserDefaults = .standard) {
        defaults.set(repoID, forKey: StartTaskKeys.addRepo)
    }

    static func efforts(for agent: TaskImplementer) -> [String] {
        switch agent {
        case .claude: ["low", "medium", "high", "xhigh", "max"]
        case .codex: ["low", "medium", "high", "xhigh"]
        }
    }

    /// The models the sheet offers for `agent`. A remembered model that is not offered stays as an
    /// extra choice, so it is not lost.
    static func models(for agent: TaskImplementer, keeping current: String) -> [String] {
        let offered = switch agent {
        case .claude: ["opus", "sonnet", "haiku"]
        case .codex: ["gpt-6-luna"]
        }
        return offered.contains(current) || current.isEmpty ? offered : offered + [current]
    }

    static func defaultModel(for agent: TaskImplementer) -> String {
        switch agent {
        case .claude: "opus"
        case .codex: "gpt-6-luna"
        }
    }

    /// The values of `slot` for `agent`: the last model and effort used for that slot and agent, else the defaults.
    /// A stored effort that the agent does not offer falls back to the default effort.
    static func slot(_ slot: StartSlot, agent: TaskImplementer, _ defaults: UserDefaults = .standard) -> RoleSlot {
        let model = defaults.string(forKey: StartTaskKeys.model(slot, agent)) ?? defaultModel(for: agent)
        let storedEffort = defaults.string(forKey: StartTaskKeys.effort(slot, agent))
        let effort = storedEffort.flatMap { efforts(for: agent).contains($0) ? $0 : nil } ?? defaultEffort
        return RoleSlot(agent: agent, model: model, effort: effort)
    }

    /// The sheet's values as last used: the mode, the session role, the independence, and each slot's agent
    /// with its remembered model and effort. A slot whose agent is off starts with the first agent that is on.
    static func values(visibility: UsageVisibility, _ defaults: UserDefaults = .standard) -> BoardStartValues {
        let mode = defaults.string(forKey: StartTaskKeys.mode).flatMap(TaskMode.init(rawValue:)) ?? .free
        let role = defaults.string(forKey: StartTaskKeys.sessionRole).flatMap(SessionRole.init(rawValue:)) ?? .implementer
        return BoardStartValues(
            mode: mode, sessionRole: role,
            session: slot(.session, agent: visibility.effective(agent(.session, defaults)), defaults),
            independent: defaults.bool(forKey: StartTaskKeys.independent),
            other: slot(.other, agent: visibility.effective(agent(.other, defaults)), defaults),
            remoteControl: defaults.object(forKey: StartTaskKeys.remoteControl) as? Bool ?? true,
            removesSelection: defaults.object(forKey: StartTaskKeys.removeSelection) as? Bool ?? true
        )
    }

    /// The open sheet's values after the agents changed in Settings: a slot whose agent is now off moves to the
    /// first agent that is on, with that agent's remembered model and effort. A slot that is still on is kept as is.
    static func corrected(_ values: BoardStartValues, for visibility: UsageVisibility,
                          _ defaults: UserDefaults = .standard) -> BoardStartValues {
        var corrected = values
        let sessionAgent = visibility.effective(values.session.agent)
        if sessionAgent != values.session.agent {
            corrected.session = slot(.session, agent: sessionAgent, defaults)
        }
        let otherAgent = visibility.effective(values.other.agent)
        if otherAgent != values.other.agent {
            corrected.other = slot(.other, agent: otherAgent, defaults)
        }
        return corrected
    }

    /// The agent last chosen for `slot`, Claude when none was.
    static func agent(_ slot: StartSlot, _ defaults: UserDefaults = .standard) -> TaskImplementer {
        defaults.string(forKey: StartTaskKeys.agent(slot)).flatMap(TaskImplementer.init(rawValue:)) ?? .claude
    }

    /// Remembers an accepted start's values. The other slot is remembered only when the start has one.
    static func remember(_ options: TaskLaunchOptions, _ defaults: UserDefaults = .standard) {
        defaults.set(options.mode.rawValue, forKey: StartTaskKeys.mode)
        defaults.set(options.sessionRole.rawValue, forKey: StartTaskKeys.sessionRole)
        defaults.set(options.other != nil, forKey: StartTaskKeys.independent)
        defaults.set(options.remoteControl, forKey: StartTaskKeys.remoteControl)
        remember(options.session, as: .session, defaults)
        if let other = options.other {
            remember(other, as: .other, defaults)
        }
    }

    private static func remember(_ choice: RoleChoice, as slot: StartSlot, _ defaults: UserDefaults) {
        defaults.set(choice.agent.rawValue, forKey: StartTaskKeys.agent(slot))
        defaults.set(choice.model, forKey: StartTaskKeys.model(slot, choice.agent))
        defaults.set(choice.effort, forKey: StartTaskKeys.effort(slot, choice.agent))
    }
}
