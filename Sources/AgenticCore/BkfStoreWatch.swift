import Foundation

/// Tells the app when the `bkf` task store has changed, so it lists again only then. The store
/// writes its `generation` file on every change. `changed()` only stats that file: no process runs
/// and nothing is parsed, so it is cheap to call every second.
///
/// The watch learns the folder and the generation it has seen from a listing (`observe`). A listing
/// whose generation is not the file's current one leaves the watch stale, so the next `changed()`
/// reports a change and no write is missed.
public final class BkfStoreWatch: @unchecked Sendable {
    /// The file's modification date and size. Nil in a watch means the file is absent.
    struct Stamp: Equatable {
        let modified: Date
        let size: Int64
    }

    private struct Watched {
        let file: URL
        var stamp: Stamp?
        var stale: Bool
    }

    private let lock = NSLock()
    private var watched: Watched?

    public init() {}

    /// Follows the store named by a listing. Call it right after each listing. The generation the
    /// listing shows is compared with the file, and an absent file counts as generation 0.
    public func observe(_ listing: BkfTaskListing) {
        let file = URL(fileURLWithPath: listing.store).appendingPathComponent("generation")
        let current = Self.currentGeneration(file)
        lock.lock()
        defer { lock.unlock() }
        watched = Watched(file: file, stamp: Self.stamp(file), stale: current != listing.generation)
    }

    /// True when the generation file changed since the last `changed()` that returned true, or
    /// since the last listing. False before any listing, and once the store is unchanged.
    public func changed() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard var state = watched else { return false }
        let now = Self.stamp(state.file)
        guard state.stale || now != state.stamp else { return false }
        state.stamp = now
        state.stale = false
        watched = state
        return true
    }

    static func stamp(_ file: URL) -> Stamp? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
              let modified = attributes[.modificationDate] as? Date,
              let size = (attributes[.size] as? NSNumber)?.int64Value
        else { return nil }
        return Stamp(modified: modified, size: size)
    }

    static func currentGeneration(_ file: URL) -> Int {
        guard let text = try? String(contentsOf: file, encoding: .utf8) else { return 0 }
        return Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    }
}
