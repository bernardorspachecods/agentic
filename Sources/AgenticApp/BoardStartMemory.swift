import AgenticCore
import Foundation

/// What the Start Task sheet shows: the agent and its model, effort and reviewer.
struct BoardStartValues: Equatable {
    var implementer: TaskImplementer
    var model: String
    var effort: String
    var reviewer: String

    /// The launch options these values make; throws the refusal of `TaskLaunchOptions`.
    func launchOptions() throws -> TaskLaunchOptions {
        try TaskLaunchOptions(implementer: implementer, model: model, effort: effort, reviewer: reviewer)
    }
}

/// The Start Task sheet's choices and their memory in user defaults: the last agent, and for each
/// agent the last model, effort and reviewer. Written only when a start is accepted, so a refused
/// start changes nothing.
enum BoardStartMemory {
    static let defaultEffort = "high"

    static func efforts(for implementer: TaskImplementer) -> [String] {
        switch implementer {
        case .claude: ["low", "medium", "high", "xhigh", "max"]
        case .codex: ["low", "medium", "high", "xhigh"]
        }
    }

    static func defaultModel(for implementer: TaskImplementer) -> String {
        switch implementer {
        case .claude: "opus"
        case .codex: "gpt-6-luna"
        }
    }

    static func lastImplementer(_ defaults: UserDefaults = .standard) -> TaskImplementer {
        defaults.string(forKey: StartTaskKeys.implementer).flatMap(TaskImplementer.init(rawValue:)) ?? .claude
    }

    /// The last values used for `implementer`, else the defaults. A stored effort that the agent does
    /// not offer falls back to the default effort.
    static func values(for implementer: TaskImplementer, _ defaults: UserDefaults = .standard) -> BoardStartValues {
        let model = defaults.string(forKey: StartTaskKeys.model(implementer)) ?? defaultModel(for: implementer)
        let storedEffort = defaults.string(forKey: StartTaskKeys.effort(implementer))
        let effort = storedEffort.flatMap { efforts(for: implementer).contains($0) ? $0 : nil } ?? defaultEffort
        let reviewer = defaults.string(forKey: StartTaskKeys.reviewer(implementer)) ?? ""
        return BoardStartValues(implementer: implementer, model: model, effort: effort, reviewer: reviewer)
    }

    /// Remembers an accepted start's values: the agent becomes the last one, and its values the last used.
    static func remember(_ options: TaskLaunchOptions, _ defaults: UserDefaults = .standard) {
        let implementer = options.implementer
        defaults.set(implementer.rawValue, forKey: StartTaskKeys.implementer)
        defaults.set(options.model, forKey: StartTaskKeys.model(implementer))
        defaults.set(options.effort, forKey: StartTaskKeys.effort(implementer))
        defaults.set(options.reviewer, forKey: StartTaskKeys.reviewer(implementer))
    }
}
