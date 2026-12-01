import Foundation

public enum TaskMode: String, CaseIterable, Equatable, Sendable {
    case free
    case implement
    case talk

    public var promptPrefix: String {
        switch self {
        case .free: ""
        case .implement: "w: "
        case .talk: "t: "
        }
    }
}
