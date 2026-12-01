import Foundation

public enum BkfError: Error, Equatable, Sendable {
    case notInstalled
    case refused(String)
    case usage(String)
    case badOutput(String)
    case unsupportedSchema(Int)
    case timedOut
}
