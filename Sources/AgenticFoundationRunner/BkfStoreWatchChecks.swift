import Foundation
import AgenticCore

/// `BkfStoreWatch` with a real generation file in a sandbox folder: unchanged, rewritten, created,
/// removed, and a listing whose generation is behind the file (stale). Sizes differ at each write
/// so the check does not depend on the clock's resolution.
func bkfStoreWatchChecks() throws -> [Outcome] {
    try withSandbox { base in
        let store = base.appendingPathComponent("store", isDirectory: true)
        try FileManager.default.createDirectory(at: store, withIntermediateDirectories: true)
        let file = store.appendingPathComponent("generation")
        func listing(_ generation: Int) throws -> BkfTaskListing {
            try BkfTaskListing.decode(Data(bkfListingJSON(generation: generation, store: store.path, tasks: []).utf8))
        }
        let watch = BkfStoreWatch()
        let beforeListing = watch.changed()
        try write(file, "1")
        watch.observe(try listing(1))
        let unchanged = watch.changed()
        try write(file, "22")
        let rewritten = watch.changed()
        let rewrittenAgain = watch.changed()
        try FileManager.default.removeItem(at: file)
        let removed = watch.changed()
        watch.observe(try listing(0))
        let stillAbsent = watch.changed()
        try write(file, "333")
        let created = watch.changed()

        let stale = BkfStoreWatch()
        try write(file, "4")
        stale.observe(try listing(3))
        let staleChange = stale.changed()
        let staleSettled = stale.changed()
        return [
            expect("bkf store watch: nothing is watched before a listing", !beforeListing, "changed() was true"),
            expect("bkf store watch: an unchanged generation is not a change", !unchanged, "changed() was true"),
            expect("bkf store watch: a rewritten generation is a change", rewritten, "changed() was false"),
            expect("bkf store watch: a change is reported once", !rewrittenAgain, "changed() was true again"),
            expect("bkf store watch: a removed file is a change", removed, "changed() was false"),
            expect("bkf store watch: an absent file after a 0 listing is not a change", !stillAbsent, "changed() was true"),
            expect("bkf store watch: a created file is a change", created, "changed() was false"),
            expect("bkf store watch: a listing behind the file leaves the watch stale", staleChange, "changed() was false"),
            expect("bkf store watch: a stale watch is settled by its next listing check", !staleSettled, "changed() was true again"),
        ]
    }
}
