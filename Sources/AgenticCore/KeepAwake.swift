import Foundation

/// What the Keep Awake hold prevents. The stored value is the raw value; a missing or unknown stored
/// value gives the default, so a bad entry never changes what the owner gets.
public enum KeepAwakeScope: String, CaseIterable, Equatable, Sendable {
    /// Idle system sleep is prevented; the display may still sleep.
    case macOnly
    /// Idle display sleep is prevented as well: the display stays on.
    case macAndDisplay

    public static let `default`: KeepAwakeScope = .macOnly

    /// The scope a stored value names, or the default when it is nil or not a known value.
    public init(stored: String?) {
        self = stored.flatMap(KeepAwakeScope.init(rawValue:)) ?? .default
    }

    public var storageValue: String { rawValue }
}

/// When the Mac is kept awake. One choice, so the modes exclude each other by construction. The stored
/// value is the raw value; a missing or unknown stored value gives the default, `never`.
public enum KeepAwakeMode: String, CaseIterable, Equatable, Sendable {
    /// The Mac is never held awake.
    case never
    /// The Mac is held awake for as long as the mode is set, and the hold is kept across launches.
    case always
    /// The Mac is held awake while at least one stored task is in the Working column.
    case whileWorking

    public static let `default`: KeepAwakeMode = .never

    /// The mode a stored value names, or the default when it is nil or not a known value.
    public init(stored: String?) {
        self = stored.flatMap(KeepAwakeMode.init(rawValue:)) ?? .default
    }

    public var storageValue: String { rawValue }

    /// True only for `whileWorking`: the only mode whose rule needs the task folder.
    public var readsTasks: Bool { self == .whileWorking }
}

/// The Keep Awake rules. Pure: the app reads the inputs and applies the result.
public enum KeepAwake {
    /// Whether the Mac is kept awake: always for `always`, never for `never`, and for `whileWorking`
    /// only while at least one task is working.
    public static func isAwake(mode: KeepAwakeMode, workingCount: Int) -> Bool {
        switch mode {
        case .never: false
        case .always: true
        case .whileWorking: workingCount >= 1
        }
    }

    /// The number of tasks in the Working column (status `working`).
    public static func workingCount(_ tasks: [TaskCard]) -> Int {
        tasks.reduce(0) { $0 + ($1.status == .working ? 1 : 0) }
    }
}
