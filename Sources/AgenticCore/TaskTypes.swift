import Foundation

/// The typed error of the one task rule the app keeps: the title. A thrown error changes nothing.
public enum TaskError: Error, Equatable, Sendable {
    /// The title is empty or only whitespace.
    case blankTitle
}
