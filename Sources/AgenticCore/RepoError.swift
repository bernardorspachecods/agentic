import Foundation

public enum RepoError: Error, Equatable, Sendable {
    case corruptFile(URL)
    case pathNotFound(String)
    case notADirectory(String)
    case duplicate(String)
    case blankName
    case unknownRepo(String)
}
