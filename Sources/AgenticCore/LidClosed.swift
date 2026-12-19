import Foundation

public enum LidClosedWake: String, CaseIterable, Equatable, Sendable {
    case untilOff
    case whileWorking

    public static let `default`: LidClosedWake = .untilOff

    public init(stored: String?) {
        self = stored.flatMap(LidClosedWake.init(rawValue:)) ?? .default
    }
}

public enum LidClosedBatteryLimit: Int, CaseIterable, Equatable, Sendable {
    case never = 0
    case five = 5
    case ten = 10
    case twenty = 20
    case thirty = 30

    public static let `default`: LidClosedBatteryLimit = .twenty

    public init(stored: Int?) {
        self = stored.flatMap(LidClosedBatteryLimit.init(rawValue:)) ?? .default
    }
}

public struct LidClosedSettings: Equatable, Sendable {
    public var isOn: Bool
    public var worksOnBattery: Bool
    public var batteryLimit: LidClosedBatteryLimit
    public var wake: LidClosedWake

    public init(isOn: Bool, worksOnBattery: Bool, batteryLimit: LidClosedBatteryLimit, wake: LidClosedWake) {
        self.isOn = isOn
        self.worksOnBattery = worksOnBattery
        self.batteryLimit = batteryLimit
        self.wake = wake
    }
}

public enum PowerSource: Equatable, Sendable {
    case charger
    case battery(percent: Int?)
}

public enum LidClosedPause: Equatable, Sendable {
    case onBattery
    case lowBattery
    case notWorking
}

public enum LidClosedDecision: Equatable, Sendable {
    case off
    case active
    case paused(LidClosedPause)
}

public enum LidClosed {
    public static let idleGrace: TimeInterval = 60

    public static func decide(_ settings: LidClosedSettings, power: PowerSource, idleFor: TimeInterval) -> LidClosedDecision {
        guard settings.isOn else { return .off }
        if case .battery(let percent) = power {
            guard settings.worksOnBattery else { return .paused(.onBattery) }
            if settings.batteryLimit != .never, percent.map({ $0 <= settings.batteryLimit.rawValue }) ?? true {
                return .paused(.lowBattery)
            }
        }
        if settings.wake == .whileWorking, idleFor >= idleGrace {
            return .paused(.notWorking)
        }
        return .active
    }
}
