import Foundation

/// The agent CLI that does a task. The raw value is the command word.
public enum TaskImplementer: String, CaseIterable, Equatable, Sendable {
    case claude
    case codex
}

/// Why launch options are refused. One case per problem; nothing is started when one is thrown.
public enum TaskLaunchError: Error, Equatable, Sendable {
    /// The model is empty, longer than 40 characters, or has a character outside `A-Z a-z 0-9 . _ -`.
    case invalidModel(String)
    /// The effort has the same shape rule as the model.
    case invalidEffort(String)
    /// The reviewer is longer than 80 characters once trimmed.
    case reviewerTooLong
}

/// The options of one task launch. They reach a shell command line, so the model and the effort
/// are accepted only in a safe shape. The reviewer is one trimmed line, and may be empty.
public struct TaskLaunchOptions: Equatable, Sendable {
    public static let maxReviewerLength = 80

    public let implementer: TaskImplementer
    public let model: String
    public let effort: String
    public let reviewer: String
    public let mode: TaskMode

    public init(
        implementer: TaskImplementer, model: String, effort: String, reviewer: String, mode: TaskMode = .free
    ) throws {
        guard model.wholeMatch(of: /[A-Za-z0-9._-]{1,40}/) != nil else {
            throw TaskLaunchError.invalidModel(model)
        }
        guard effort.wholeMatch(of: /[A-Za-z0-9._-]{1,40}/) != nil else {
            throw TaskLaunchError.invalidEffort(effort)
        }
        let line = String(reviewer.map { $0.isNewline ? " " : $0 })
            .trimmingCharacters(in: .whitespaces)
        guard line.count <= Self.maxReviewerLength else {
            throw TaskLaunchError.reviewerTooLong
        }
        self.implementer = implementer
        self.model = model
        self.effort = effort
        self.reviewer = line
        self.mode = mode
    }
}
