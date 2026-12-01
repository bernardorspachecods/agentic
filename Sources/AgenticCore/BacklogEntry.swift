import Foundation

public struct BacklogEntry: Equatable, Sendable {
    public let file: String
    public let heading: String
    public let body: String
    public let key: String

    public init(file: String, heading: String, body: String, key: String) {
        self.file = file
        self.heading = heading
        self.body = body
        self.key = key
    }
}
