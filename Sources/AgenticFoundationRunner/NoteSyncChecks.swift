import Foundation
import AgenticCore

/// `NoteSync.decide`: one check per row, plus the order of the rules where rows overlap.
func noteSyncChecks() throws -> [Outcome] {
    typealias Sync = NoteSync
    return [
        expectEqual("sync: disk gone is missing", Sync.decide(loaded: "a", editor: "a", disk: nil), .missing),
        expectEqual("sync: disk gone is missing even with unsaved editor text",
                    Sync.decide(loaded: "a", editor: "b", disk: nil), .missing),
        expectEqual("sync: disk equal to loaded is unchanged", Sync.decide(loaded: "a", editor: "a", disk: "a"), .unchanged),
        expectEqual("sync: unchanged wins over unsaved editor text",
                    Sync.decide(loaded: "a", editor: "b", disk: "a"), .unchanged),
        expectEqual("sync: disk equal to editor (not loaded) is converged",
                    Sync.decide(loaded: "a", editor: "c", disk: "c"), .converged),
        expectEqual("sync: converged is not conflict when editor differs from loaded",
                    Sync.decide(loaded: "a", editor: "c", disk: "c"), .converged),
        expectEqual("sync: disk changed, editor has no unsaved text is reload",
                    Sync.decide(loaded: "a", editor: "a", disk: "b"), .reload),
        expectEqual("sync: disk changed, editor has unsaved text is conflict",
                    Sync.decide(loaded: "a", editor: "b", disk: "c"), .conflict),
        expectEqual("sync: empty loaded text, disk written, no editor edit is reload",
                    Sync.decide(loaded: "", editor: "", disk: "x"), .reload),
        expectEqual("sync: disk and editor both empty but loaded not is converged",
                    Sync.decide(loaded: "x", editor: "", disk: ""), .converged),
    ]
}
