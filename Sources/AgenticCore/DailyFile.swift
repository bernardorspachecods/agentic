import Foundation

/// The Daily file at one fixed location: a single plain-Markdown file, read and replaced as a whole.
///
/// Writes are atomic: the text replaces the file in one step, so a reader never sees half of it.
/// A write creates the file when it is missing, but never creates the folder that holds it.
public struct DailyFile: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// The file's text as UTF-8, or nil when the file does not exist. A file that exists but cannot
    /// be read throws.
    public func read() throws -> String? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// Replaces the file's text atomically, creating the file if it is missing. Throws when the
    /// folder that should hold the file does not exist.
    public func write(_ text: String) throws {
        try Data(text.utf8).write(to: url, options: .atomic)
    }

    /// The file's modification date, or nil when the file is missing. Read from the file system on
    /// each call: `URL.resourceValues` caches its answer on the URL, which would hide later changes.
    public func stamp() -> Date? {
        try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
    }
}
