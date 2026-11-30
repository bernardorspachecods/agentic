/// Whether the app's windows stay behind the other apps' windows. The agent test copy always does. The owner's app
/// does until it first becomes active, when it was started with `--behind` (`scripts/restart-app.sh`), and never
/// otherwise. Pure: the App target applies the answer to its windows (`Foreground`). The levels are the raw values of
/// `NSWindow.Level`, so Core needs no AppKit.
public enum StayBehind: Equatable, Sendable {
    case always
    case untilActive
    case never

    /// The launch argument `scripts/restart-app.sh` passes to the owner's app.
    public static let launchArgument = "--behind"
    /// `NSWindow.Level.normal`.
    public static let normalLevel = 0
    /// One level below normal: where the windows that stay behind are put.
    public static let behindLevel = normalLevel - 1
    /// `NSWindow.Level.statusBar`. The menu bar item and the menus keep their own levels from here up.
    public static let statusBarLevel = 25

    /// The answer for a build channel and the launch arguments. The one rule that reads the arguments.
    public init(channel: BuildChannel, arguments: [String]) {
        if !channel.takesForeground {
            self = .always
        } else if arguments.contains(Self.launchArgument) {
            self = .untilActive
        } else {
            self = .never
        }
    }

    /// Whether windows stay behind now, given whether the app has become active since it launched.
    public func staysBehind(hasBeenActive: Bool) -> Bool {
        switch self {
        case .always: true
        case .untilActive: !hasBeenActive
        case .never: false
        }
    }

    /// Whether the agent test copy's observer puts a window at `level` at the behind level: every level from the behind
    /// level up to, not including, the status bar's. Sheets take their parent's level, so they are covered too.
    public static func lowers(level: Int) -> Bool {
        level >= behindLevel && level < statusBarLevel
    }
}
