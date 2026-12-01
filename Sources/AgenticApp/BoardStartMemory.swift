import AgenticCore
import Foundation

enum StartSlot: String, CaseIterable {
    case session
    case other
}

struct RoleSlot: Equatable {
    var agent: TaskImplementer
    var model: String
    var effort: String

    func choice() throws -> RoleChoice {
        try RoleChoice(agent: agent, model: model, effort: effort)
    }
}

struct BoardStartValues: Equatable {
    var mode: TaskMode = .free
    var sessionRole: SessionRole = .implementer
    var session: RoleSlot
    var independent: Bool
    var other: RoleSlot
    var remoteControl = true
    var removesSelection = true

    func launchOptions() throws -> TaskLaunchOptions {
        TaskLaunchOptions(
            mode: mode, sessionRole: sessionRole, session: try session.choice(),
            other: independent ? try other.choice() : nil, remoteControl: remoteControl
        )
    }
}

enum BoardStartMemory {
    static let defaultEffort = "high"

    static func addChoice(_ defaults: UserDefaults = .standard) -> AddTaskChoice {
        defaults.string(forKey: StartTaskKeys.addChoice).flatMap(AddTaskChoice.init(rawValue:)) ?? .start
    }

    static func rememberAddChoice(_ choice: AddTaskChoice, _ defaults: UserDefaults = .standard) {
        guard choice.isRemembered else { return }
        defaults.set(choice.rawValue, forKey: StartTaskKeys.addChoice)
    }

    static func rememberRemoveSelection(_ removes: Bool, _ defaults: UserDefaults = .standard) {
        defaults.set(removes, forKey: StartTaskKeys.removeSelection)
    }

    static func addRepoID(_ defaults: UserDefaults = .standard) -> String? {
        defaults.string(forKey: StartTaskKeys.addRepo)
    }

    static func rememberAddRepo(_ repoID: String, _ defaults: UserDefaults = .standard) {
        defaults.set(repoID, forKey: StartTaskKeys.addRepo)
    }

    static func efforts(for agent: TaskImplementer) -> [String] {
        switch agent {
        case .claude: ["low", "medium", "high", "xhigh", "max"]
        case .codex: ["low", "medium", "high", "xhigh"]
        }
    }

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

    static func slot(_ slot: StartSlot, agent: TaskImplementer, _ defaults: UserDefaults = .standard) -> RoleSlot {
        let model = defaults.string(forKey: StartTaskKeys.model(slot, agent)) ?? defaultModel(for: agent)
        let storedEffort = defaults.string(forKey: StartTaskKeys.effort(slot, agent))
        let effort = storedEffort.flatMap { efforts(for: agent).contains($0) ? $0 : nil } ?? defaultEffort
        return RoleSlot(agent: agent, model: model, effort: effort)
    }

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

    static func agent(_ slot: StartSlot, _ defaults: UserDefaults = .standard) -> TaskImplementer {
        defaults.string(forKey: StartTaskKeys.agent(slot)).flatMap(TaskImplementer.init(rawValue:)) ?? .claude
    }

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
