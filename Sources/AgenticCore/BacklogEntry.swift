import Foundation

/// One backlog entry: a `###` section of a repo's backlog file, read as text. Entries are only read;
/// nothing in Agentic writes a backlog file.
public struct BacklogEntry: Equatable, Sendable {
    /// The file, relative to the repo root (for example `plans/backlog.md`).
    public let file: String
    public let heading: String
    public let body: String
    /// `backlog:<file>#<heading>`; a repeated heading in the same file gets `~2`, `~3`, in order.
    public let key: String

    public init(file: String, heading: String, body: String, key: String) {
        self.file = file
        self.heading = heading
        self.body = body
        self.key = key
    }
}
