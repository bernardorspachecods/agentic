import AgenticCore
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class LidClosedModel {
    static let pollSeconds = 10
    static let pollInterval: Duration = .seconds(pollSeconds)

    private(set) var isOn: Bool
    var worksOnBattery: Bool {
        didSet {
            guard worksOnBattery != oldValue else { return }
            defaults.set(worksOnBattery, forKey: SettingsKeys.lidClosedOnBattery)
            Task { await refresh() }
        }
    }
    var batteryLimit: LidClosedBatteryLimit {
        didSet {
            guard batteryLimit != oldValue else { return }
            defaults.set(batteryLimit.rawValue, forKey: SettingsKeys.lidClosedBatteryLimit)
            Task { await refresh() }
        }
    }
    var wake: LidClosedWake {
        didSet {
            guard wake != oldValue else { return }
            defaults.set(wake.rawValue, forKey: SettingsKeys.lidClosedWake)
            lastBusy = Date()
            Task { await refresh() }
        }
    }
    private(set) var decision: LidClosedDecision = .off
    private(set) var failed = false
    private(set) var setupFailed = false
    private(set) var isSettingUp = false

    private let sessions: ClaudeSessions
    private let defaults: UserDefaults
    private let runner: any ProcessRunning
    private var sleep: LidClosedSleep
    private let systemEnabled = BuildChannel.current.runsKeepAwake
    private var lastBusy = Date()
    private var pollTask: Task<Void, Never>?
    private var terminateObserver: NSObjectProtocol?

    init(
        sessions: ClaudeSessions = ClaudeSessions(),
        defaults: UserDefaults = .standard,
        runner: any ProcessRunning = FoundationProcessRunner()
    ) {
        self.sessions = sessions
        self.defaults = defaults
        self.runner = runner
        isOn = defaults.bool(forKey: SettingsKeys.lidClosedOn)
        worksOnBattery = defaults.object(forKey: SettingsKeys.lidClosedOnBattery) as? Bool ?? true
        batteryLimit = LidClosedBatteryLimit(stored: defaults.object(forKey: SettingsKeys.lidClosedBatteryLimit) as? Int)
        wake = LidClosedWake(stored: defaults.string(forKey: SettingsKeys.lidClosedWake))
        sleep = LidClosedSleep(
            read: { LidClosedSystem.sleepState() },
            runner: runner,
            engaged: defaults.bool(forKey: SettingsKeys.lidClosedEngaged),
            persist: { defaults.set($0, forKey: SettingsKeys.lidClosedEngaged) }
        )
        terminateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.quit() }
        }
    }

    func start() {
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled, self != nil {
                await self?.refresh()
                try? await Task.sleep(for: Self.pollInterval)
            }
        }
    }

    func setOn(_ on: Bool) {
        guard !isSettingUp else { return }
        setupFailed = false
        guard on, systemEnabled else {
            store(on)
            return
        }
        if sleep.isPermitted() {
            store(true)
            return
        }
        isSettingUp = true
        let runner = runner
        Task {
            _ = await Task.detached(priority: .userInitiated) {
                LidClosedSetup.install(user: NSUserName(), prompt: Strings.lidClosedPasswordPrompt, runner: runner)
            }.value
            isSettingUp = false
            if sleep.isPermitted() {
                store(true)
            } else {
                setupFailed = true
            }
        }
    }

    func refresh() async {
        guard !isSettingUp else { return }
        guard systemEnabled else {
            decision = isOn ? .active : .off
            return
        }
        if isOn, wake == .whileWorking, await sessions.busyCountInBackground() > 0 {
            lastBusy = Date()
        }
        let next = LidClosed.decide(
            currentSettings,
            power: LidClosedSystem.powerSource(),
            idleFor: Date().timeIntervalSince(lastBusy)
        )
        decision = next
        failed = !sleep.apply(disable: next == .active, sleepIfClosed: true)
    }

    private var currentSettings: LidClosedSettings {
        LidClosedSettings(isOn: isOn, worksOnBattery: worksOnBattery, batteryLimit: batteryLimit, wake: wake)
    }

    private func store(_ on: Bool) {
        isOn = on
        defaults.set(on, forKey: SettingsKeys.lidClosedOn)
        lastBusy = Date()
        Task { await refresh() }
    }

    private func quit() {
        pollTask?.cancel()
        pollTask = nil
        if systemEnabled {
            _ = sleep.apply(disable: false, sleepIfClosed: false)
        }
    }
}
