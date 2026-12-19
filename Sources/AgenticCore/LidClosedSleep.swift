import Foundation

public struct SleepState: Equatable, Sendable {
    public let sleepDisabled: Bool
    public let lidClosed: Bool
    public let lidCausesSleep: Bool

    public init(sleepDisabled: Bool, lidClosed: Bool, lidCausesSleep: Bool) {
        self.sleepDisabled = sleepDisabled
        self.lidClosed = lidClosed
        self.lidCausesSleep = lidCausesSleep
    }
}

public struct LidClosedSleep {
    static let timeout: TimeInterval = 5
    static let sudo = URL(fileURLWithPath: "/usr/bin/sudo")
    static let pmset = URL(fileURLWithPath: "/usr/bin/pmset")

    private let read: () -> SleepState?
    private let runner: any ProcessRunning
    private let persist: (Bool) -> Void
    private var engaged: Bool
    private var sleepPending = false

    public init(
        read: @escaping () -> SleepState?, runner: any ProcessRunning, engaged: Bool,
        persist: @escaping (Bool) -> Void
    ) {
        self.read = read
        self.runner = runner
        self.engaged = engaged
        self.persist = persist
    }

    public func isPermitted() -> Bool {
        setDisableSleep(engaged)
    }

    public mutating func apply(disable: Bool, sleepIfClosed: Bool) -> Bool {
        guard let state = read() else { return false }
        if disable {
            sleepPending = false
            return engage(state)
        }
        let restored = restore(sleepIfClosed: sleepIfClosed)
        settle()
        return restored
    }

    private mutating func engage(_ state: SleepState) -> Bool {
        guard !state.sleepDisabled else { return true }
        let wasEngaged = engaged
        engaged = true
        persist(true)
        guard setDisableSleep(true) else {
            engaged = wasEngaged
            persist(wasEngaged)
            return false
        }
        return true
    }

    private mutating func restore(sleepIfClosed: Bool) -> Bool {
        guard engaged else { return true }
        guard setDisableSleep(false) else { return false }
        engaged = false
        persist(false)
        sleepPending = sleepIfClosed
        return true
    }

    private mutating func settle() {
        guard sleepPending, let state = read(), !state.sleepDisabled else { return }
        sleepPending = false
        guard state.lidClosed, state.lidCausesSleep else { return }
        _ = run(Self.pmset, ["sleepnow"])
    }

    private func setDisableSleep(_ on: Bool) -> Bool {
        run(Self.sudo, ["-n", Self.pmset.path, "-a", "disablesleep", on ? "1" : "0"])
    }

    private func run(_ executable: URL, _ arguments: [String]) -> Bool {
        do {
            return try runner.run(executable, arguments: arguments, environment: [:], timeout: Self.timeout).status == 0
        } catch {
            return false
        }
    }
}
