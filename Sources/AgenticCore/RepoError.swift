import Foundation

/// The typed errors of `RepoStore`. Each names what was refused. A thrown error writes nothing.
public enum RepoError: Error, Equatable, Sendable {
    /// The list file exists but cannot be decoded. It is left exactly as it was.
    case corruptFile(URL)
    /// The path does not exist (a broken link counts).
    case pathNotFound(String)
    /// The path exists but is not a directory.
    case notADirectory(String)
    /// Another repo already has this directory, under any spelling or through a link.
    case duplicate(String)
    /// The name is empty or only whitespace.
    case blankName
    /// No repo has this id.
    case unknownRepo(String)
}
