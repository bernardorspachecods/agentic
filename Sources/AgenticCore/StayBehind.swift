public enum StayBehind: Equatable, Sendable {
    case always
    case untilActive
    case never

    public static let launchArgument = "--behind"
    public static let normalLevel = 0
    public static let behindLevel = normalLevel - 1
    public static let statusBarLevel = 25

    public init(channel: BuildChannel, arguments: [String]) {
        if !channel.takesForeground {
            self = .always
        } else if arguments.contains(Self.launchArgument) {
            self = .untilActive
        } else {
            self = .never
        }
    }

    public func staysBehind(hasBeenActive: Bool) -> Bool {
        switch self {
        case .always: true
        case .untilActive: !hasBeenActive
        case .never: false
        }
    }

    public static func lowers(level: Int) -> Bool {
        level >= behindLevel && level < statusBarLevel
    }
}
