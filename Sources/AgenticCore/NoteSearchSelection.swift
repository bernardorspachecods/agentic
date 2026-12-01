import Foundation

public enum SearchSelection {
    public struct Saved: Equatable, Sendable {
        public let key: NoteKey?

        public init(key: NoteKey?) {
            self.key = key
        }
    }

    public enum Change: Equatable, Sendable {
        case keep
        case select(NoteKey?)
    }

    public struct Decision: Equatable, Sendable {
        public let change: Change
        public let saved: Saved?
        public let autoSelected: Bool
    }

    public static func decide(
        matches: [NoteKey],
        queryIsBlank: Bool,
        current: NoteKey?,
        currentIsAuto: Bool,
        saved: Saved?,
        savedExists: Bool
    ) -> Decision {
        if queryIsBlank {
            guard let saved, currentIsAuto else {
                return Decision(change: .keep, saved: nil, autoSelected: false)
            }
            let target = savedExists ? saved.key : nil
            return Decision(change: .select(target), saved: nil, autoSelected: false)
        }
        let search = saved ?? Saved(key: current)
        guard matches.count == 1, let only = matches.first, only != current else {
            return Decision(change: .keep, saved: search, autoSelected: currentIsAuto)
        }
        return Decision(change: .select(only), saved: search, autoSelected: true)
    }
}
