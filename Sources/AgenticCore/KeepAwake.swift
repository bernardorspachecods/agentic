import Foundation

public enum KeepAwakeScope: String, CaseIterable, Equatable, Sendable {
    case macOnly
    case macAndDisplay

    public static let `default`: KeepAwakeScope = .macOnly

    public init(stored: String?) {
        self = stored.flatMap(KeepAwakeScope.init(rawValue:)) ?? .default
    }

    public var storageValue: String { rawValue }
}

public enum KeepAwakeMode: String, CaseIterable, Equatable, Sendable {
    case never
    case always
    case whileWorking

    public static let `default`: KeepAwakeMode = .never

    public init(stored: String?) {
        self = stored.flatMap(KeepAwakeMode.init(rawValue:)) ?? .default
    }

    public var storageValue: String { rawValue }

    public var readsTasks: Bool { self == .whileWorking }
}

public enum KeepAwake {
    public static func isAwake(mode: KeepAwakeMode, workingCount: Int) -> Bool {
        switch mode {
        case .never: false
        case .always: true
        case .whileWorking: workingCount >= 1
        }
    }

    public static func workingCount(_ tasks: [BkfTask]) -> Int {
        tasks.reduce(0) { $0 + ($1.status == .working ? 1 : 0) }
    }
}
