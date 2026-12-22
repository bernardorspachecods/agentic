public enum StayBehind: Equatable, Sendable {
    case always
    case never

    public static let normalLevel = 0
    public static let behindLevel = normalLevel - 1
    public static let statusBarLevel = 25

    public init(channel: BuildChannel) {
        self = channel.takesForeground ? .never : .always
    }

    public static func lowers(level: Int) -> Bool {
        level >= behindLevel && level < statusBarLevel
    }
}
