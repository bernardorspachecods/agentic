import Foundation

public final class BkfStoreWatch: @unchecked Sendable {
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

    public func observe(_ listing: BkfTaskListing) {
        let file = URL(fileURLWithPath: listing.store).appendingPathComponent("generation")
        let current = Self.currentGeneration(file)
        lock.lock()
        defer { lock.unlock() }
        watched = Watched(file: file, stamp: Self.stamp(file), stale: current != listing.generation)
    }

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
