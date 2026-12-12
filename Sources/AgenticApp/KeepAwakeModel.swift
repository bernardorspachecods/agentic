import AgenticCore
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class KeepAwakeModel {
    static let pollSeconds = 10
    static let pollInterval: Duration = .seconds(pollSeconds)

    var mode: KeepAwakeMode {
        didSet {
            guard mode != oldValue else { return }
            defaults.set(mode.storageValue, forKey: SettingsKeys.keepAwakeMode)
            modeChanged()
        }
    }
    var scope: KeepAwakeScope {
        didSet {
            guard scope != oldValue else { return }
            defaults.set(scope.storageValue, forKey: SettingsKeys.keepAwakeScope)
            apply()
        }
    }
    private(set) var workingCount = 0
    private(set) var holdFailed = false

    private let sessions: ClaudeSessionStatuses
    private let defaults: UserDefaults
    private let assertion: KeepAwakeAssertion
    private var pollTask: Task<Void, Never>?
    private var terminateObserver: NSObjectProtocol?

    init(
        sessions: ClaudeSessionStatuses = ClaudeSessionStatuses(),
        defaults: UserDefaults = .standard,
        assertion: KeepAwakeAssertion = KeepAwakeAssertion()
    ) {
        self.sessions = sessions
        self.defaults = defaults
        self.assertion = assertion
        mode = KeepAwakeMode(stored: defaults.string(forKey: SettingsKeys.keepAwakeMode))
        scope = KeepAwakeScope(stored: defaults.string(forKey: SettingsKeys.keepAwakeScope))
        terminateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.quit() }
        }
    }

    var isAwake: Bool {
        KeepAwake.isAwake(mode: mode, workingCount: workingCount)
    }

    var isHolding: Bool {
        isAwake && !holdFailed
    }

    func start() {
        if mode.readsSessions {
            startPolling()
        }
        apply()
    }

    private func modeChanged() {
        pollTask?.cancel()
        pollTask = nil
        if mode.readsSessions {
            startPolling()
        } else {
            workingCount = 0
        }
        apply()
    }

    private func startPolling() {
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled, self != nil {
                await self?.readWorkingCount()
                try? await Task.sleep(for: Self.pollInterval)
            }
        }
    }

    private func readWorkingCount() async {
        guard mode.readsSessions else { return }
        let sessions = sessions
        let count = await Task.detached(priority: .utility) {
            (try? sessions.busyCount()) ?? 0
        }.value
        guard mode.readsSessions else { return }
        workingCount = count
        apply()
    }

    private func apply() {
        if isAwake, BuildChannel.current.runsKeepAwake {
            holdFailed = !assertion.hold(scope)
        } else {
            assertion.release()
            holdFailed = false
        }
    }

    private func quit() {
        pollTask?.cancel()
        pollTask = nil
        assertion.release()
    }
}
