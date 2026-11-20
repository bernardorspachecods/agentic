import AgenticCore
import Foundation

/// What the Start Task sheet shows: the agent and its model, effort and reviewer.
struct BoardStartValues: Equatable {
    var implementer: TaskImplementer
    var model: String
    var effort: String
    var reviewer: String
    var mode: TaskMode = .free

    /// The launch options these values make; throws the refusal of `TaskLaunchOptions`.
    func launchOptions() throws -> TaskLaunchOptions {
        try TaskLaunchOptions(implementer: implementer, model: model, effort: effort, reviewer: reviewer, mode: mode)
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

    /// The models the sheet offers for `implementer`. A remembered model that is not offered stays as an
    /// extra choice, so it is not lost.
    static func models(for implementer: TaskImplementer, keeping current: String) -> [String] {
        let offered = switch implementer {
        case .claude: ["opus", "sonnet", "haiku"]
        case .codex: ["gpt-6-luna"]
        }
        return offered.contains(current) || current.isEmpty ? offered : offered + [current]
    }

    /// The reviewer choices, in the order the sheet shows them. The empty choice is None.
    static let reviewerChoices = [
        "", Strings.reviewerMe, Strings.reviewerOpus, Strings.reviewerSonnet, Strings.reviewerHaiku, Strings.reviewerCodex,
    ]

    /// The reviewer choices, with a remembered reviewer that is not one of them kept as an extra choice.
    static func reviewers(keeping current: String) -> [String] {
        reviewerChoices.contains(current) ? reviewerChoices : reviewerChoices + [current]
    }

    /// The text a reviewer choice shows: the empty choice reads as None.
    static func reviewerName(_ reviewer: String) -> String {
        reviewer.isEmpty ? Strings.reviewerNone : reviewer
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
        let mode = defaults.string(forKey: StartTaskKeys.mode).flatMap(TaskMode.init(rawValue:)) ?? .free
        return BoardStartValues(implementer: implementer, model: model, effort: effort, reviewer: reviewer, mode: mode)
    }

    /// Remembers an accepted start's values: the agent becomes the last one, and its values the last used.
    static func remember(_ options: TaskLaunchOptions, _ defaults: UserDefaults = .standard) {
        let implementer = options.implementer
        defaults.set(implementer.rawValue, forKey: StartTaskKeys.implementer)
        defaults.set(options.model, forKey: StartTaskKeys.model(implementer))
        defaults.set(options.effort, forKey: StartTaskKeys.effort(implementer))
        defaults.set(options.reviewer, forKey: StartTaskKeys.reviewer(implementer))
        defaults.set(options.mode.rawValue, forKey: StartTaskKeys.mode)
    }
}
