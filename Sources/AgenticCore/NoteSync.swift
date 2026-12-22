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

    public enum SaveAction: Equatable, Sendable {
        case unchanged
        case write
        case converged
        case gone
        case conflict
    }

    public static func savesCopyWhenGone(loaded: String?, editor: String, isRepoNote: Bool) -> Bool {
        isRepoNote && editor != (loaded ?? "")
    }

    public static func holdsUnsaved(loaded: String?, editor: String, edited: Bool) -> Bool {
        edited && editor != (loaded ?? "")
    }

    public static func savesCopy(discarded: String, keeping: String?, copied: String?, isRepoNote: Bool) -> Bool {
        isRepoNote && !NoteRules.isBlank(discarded) && discarded != keeping && discarded != copied
    }

    public static func holdsSelection(saved: Bool, fileExists: Bool) -> Bool {
        !saved && fileExists
    }

    public static func save(loaded: String?, editor: String, disk: String?, recreatesMissing: Bool) -> SaveAction {
        guard editor != (loaded ?? "") else { return .unchanged }
        guard let disk else { return recreatesMissing ? .write : .gone }
        if disk == loaded { return .write }
        if disk == editor { return .converged }
        return .conflict
    }
}
