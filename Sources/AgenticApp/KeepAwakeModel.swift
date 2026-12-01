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

    private let client: BkfClient
    private let defaults: UserDefaults
    private let assertion: KeepAwakeAssertion
    private var pollTask: Task<Void, Never>?
    private var terminateObserver: NSObjectProtocol?

    init(
        client: BkfClient = BkfClient(),
        defaults: UserDefaults = .standard,
        assertion: KeepAwakeAssertion = KeepAwakeAssertion()
    ) {
        self.client = client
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
        if mode.readsTasks {
            startPolling()
        }
        apply()
    }

    private func modeChanged() {
        pollTask?.cancel()
        pollTask = nil
        if mode.readsTasks {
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
        guard mode.readsTasks else { return }
        let client = client
        let count = await Task.detached(priority: .utility) {
            Self.countWorking(client: client)
        }.value
        guard mode.readsTasks else { return }
        workingCount = count
        apply()
    }

    nonisolated private static func countWorking(client: BkfClient) -> Int {
        guard let tasks = try? client.list().tasks else { return 0 }
        guard let windows = try? BoardLiveTasks.currentWindows(for: tasks, tmux: TmuxLocator.find()) else { return 0 }
        return KeepAwake.workingCount(BoardLiveTasks.listed(tasks, windows: windows))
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
