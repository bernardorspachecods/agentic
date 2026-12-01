import Foundation

public enum NoteSync {
    public enum Action: Equatable, Sendable {
        case unchanged
        case reload
        case converged
        case conflict
        case missing
    }

    public static func decide(loaded: String, editor: String, disk: String?) -> Action {
        guard let disk else { return .missing }
        if disk == loaded { return .unchanged }
        if disk == editor { return .converged }
        if editor == loaded { return .reload }
        return .conflict
    }
}
