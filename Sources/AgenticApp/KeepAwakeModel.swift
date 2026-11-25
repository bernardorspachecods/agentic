import AgenticCore
import AppKit
import Foundation
import Observation

/// Keep Awake: holds the Mac awake as the owner's mode says. Owns the two settings (saved to the user's
/// defaults), the timer that reads the Working tasks in `whileWorking`, and the one power assertion. The
/// rule is `KeepAwake.isAwake` in Core; this model reads the task folder off the main actor and applies
/// the result. It runs with or without a window, so it is created once in `AgenticMain`, and its values
/// are changed only in the Settings tab.
@MainActor
@Observable
final class KeepAwakeModel {
    /// How often the `whileWorking` mode reads the task folder, in seconds; the Settings tab says it too.
    static let pollSeconds = 10
    static let pollInterval: Duration = .seconds(pollSeconds)

    /// When the Mac is kept awake. Changing it starts or stops the timer and applies at once.
    var mode: KeepAwakeMode {
        didSet {
            guard mode != oldValue else { return }
            defaults.set(mode.storageValue, forKey: SettingsKeys.keepAwakeMode)
            modeChanged()
        }
    }
    /// What the hold prevents. Applies at once to an active hold.
    var scope: KeepAwakeScope {
        didSet {
            guard scope != oldValue else { return }
            defaults.set(scope.storageValue, forKey: SettingsKeys.keepAwakeScope)
            apply()
        }
    }
    /// The tasks in Working as of the last read. Zero outside `whileWorking`, when nothing reads the folder.
    private(set) var workingCount = 0
    /// True when the system refused the hold, so the Mac is not kept awake although the rule says so.
    private(set) var holdFailed = false

    private let client: BkfClient
    private let defaults: UserDefaults
    private let assertion: KeepAwakeAssertion
    private var pollTask: Task<Void, Never>?
    private var terminateObserver: NSObjectProtocol?

    /// - Parameters:
    ///   - client: the `bkf` client; the one that finds `bkf` on the login `PATH` by default.
    ///   - defaults: where the two settings are saved.
    ///   - assertion: the power assertion; a test may pass its own.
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

    /// Whether the Mac is kept awake now, from the mode and the working count.
    var isAwake: Bool {
        KeepAwake.isAwake(mode: mode, workingCount: workingCount)
    }

    /// True exactly while the power assertion is held: the rule says the Mac is kept awake and the system
    /// did not refuse the hold. The menu bar and the toolbar read it; nothing else decides it.
    var isHolding: Bool {
        isAwake && !holdFailed
    }

    /// Starts the timer when the mode reads the tasks, and applies the mode. Called once at launch, like
    /// the usage polling; a saved `always` holds the Mac from the start.
    func start() {
        if mode.readsTasks {
            startPolling()
        }
        apply()
    }

    // MARK: - Private

    /// Starts or stops the timer for the new mode, then applies it.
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

    /// Reads the folder now and then every `pollInterval`, while the mode is `whileWorking`. The read runs
    /// off the main actor.
    private func startPolling() {
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled, self != nil {
                await self?.readWorkingCount()
                try? await Task.sleep(for: Self.pollInterval)
            }
        }
    }

    /// Counts the working tasks whose window is open, the rule the Board applies to its cards. A folder or
    /// window list that cannot be read counts as zero. A read that finishes after the mode stopped reading
    /// the tasks is dropped.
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

    /// The listing, filtered by the open windows, counted as working. Runs off the main actor.
    nonisolated private static func countWorking(client: BkfClient) -> Int {
        guard let tasks = try? client.list().tasks else { return 0 }
        guard let windows = try? BoardLiveTasks.currentWindows(for: tasks, tmux: TmuxLocator.find()) else { return 0 }
        return KeepAwake.workingCount(BoardLiveTasks.listed(tasks, windows: windows))
    }

    /// Applies the rule: one hold while the Mac is to be kept awake, none otherwise. A changed scope
    /// replaces the hold (the assertion does that).
    /// The agent test copy (`BuildChannel.runsKeepAwake` false) never holds the assertion.
    private func apply() {
        if isAwake, BuildChannel.current.runsKeepAwake {
            holdFailed = !assertion.hold(scope)
        } else {
            assertion.release()
            holdFailed = false
        }
    }

    /// Stops the timer and releases the hold when the app quits.
    private func quit() {
        pollTask?.cancel()
        pollTask = nil
        assertion.release()
    }
}
