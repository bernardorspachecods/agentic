import Foundation
import AgenticCore

final class LidClosedMachine: ProcessRunning, @unchecked Sendable {
    struct Call: Equatable {
        let executable: String
        let arguments: [String]
        let environment: [String: String]
        let timeout: TimeInterval?

        var line: String { ([executable] + arguments).joined(separator: " ") }
    }

    var state: SleepState
    var readable = true
    var failing = false
    var lagging = false
    private(set) var calls: [Call] = []
    private(set) var persisted: [Bool] = []
    private(set) var events: [String] = []

    init(_ state: SleepState) {
        self.state = state
    }

    var lines: [String] { calls.map(\.line) }

    func run(_ executable: URL, arguments: [String], environment: [String: String]) throws -> ProcessResult {
        try run(executable, arguments: arguments, environment: environment, timeout: nil)
    }

    func run(_ executable: URL, arguments: [String], environment: [String: String], timeout: TimeInterval?) throws -> ProcessResult {
        let call = Call(executable: executable.path, arguments: arguments, environment: environment, timeout: timeout)
        calls.append(call)
        events.append("run \(call.line)")
        if failing {
            return ProcessResult(status: 1, stdout: "", stderr: "refused")
        }
        if !lagging, arguments.count == 5, arguments[3] == "disablesleep" {
            state = SleepState(sleepDisabled: arguments[4] == "1", lidClosed: state.lidClosed, lidCausesSleep: state.lidCausesSleep)
        }
        return ProcessResult(status: 0, stdout: "", stderr: "")
    }

    func read() -> SleepState? {
        readable ? state : nil
    }

    func persist(_ value: Bool) {
        persisted.append(value)
        events.append("persist \(value)")
    }
}

private let lidClosedSet1 = "/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 1"
private let lidClosedSet0 = "/usr/bin/sudo -n /usr/bin/pmset -a disablesleep 0"
private let lidClosedSleepNow = "/usr/bin/pmset sleepnow"
private let lidClosedAwake = SleepState(sleepDisabled: false, lidClosed: false, lidCausesSleep: false)
private let lidClosedClosedLid = SleepState(sleepDisabled: true, lidClosed: true, lidCausesSleep: true)

private func lidClosedSleepFor(_ machine: LidClosedMachine, engaged: Bool = false) -> LidClosedSleep {
    LidClosedSleep(read: machine.read, runner: machine, engaged: engaged, persist: machine.persist)
}

func lidClosedDecisionChecks() -> [Outcome] {
    func settings(on: Bool = true, battery: Bool = true, limit: LidClosedBatteryLimit = .twenty,
                  wake: LidClosedWake = .untilOff) -> LidClosedSettings {
        LidClosedSettings(isOn: on, worksOnBattery: battery, batteryLimit: limit, wake: wake)
    }
    func decide(_ value: LidClosedSettings, _ power: PowerSource = .charger, idle: TimeInterval = 0) -> LidClosedDecision {
        LidClosed.decide(value, power: power, idleFor: idle)
    }
    let onBattery = PowerSource.battery(percent: 50)
    return [
        expectEqual("lid closed: off when the switch is off", decide(settings(on: false)), .off),
        expectEqual("lid closed: active on the charger", decide(settings()), .active),
        expectEqual("lid closed: on battery pauses when work on battery is off",
                    decide(settings(battery: false), onBattery), .paused(.onBattery)),
        expectEqual("lid closed: on battery is active when work on battery is on",
                    decide(settings(), onBattery), .active),
        expectEqual("lid closed: a battery at the limit pauses", decide(settings(), .battery(percent: 20)), .paused(.lowBattery)),
        expectEqual("lid closed: a battery one point above the limit is active",
                    decide(settings(), .battery(percent: 21)), .active),
        expectEqual("lid closed: a battery at five percent pauses under a five percent limit",
                    decide(settings(limit: .five), .battery(percent: 5)), .paused(.lowBattery)),
        expectEqual("lid closed: a battery at six percent is active under a five percent limit",
                    decide(settings(limit: .five), .battery(percent: 6)), .active),
        expectEqual("lid closed: an unreadable battery level pauses under a limit",
                    decide(settings(), .battery(percent: nil)), .paused(.lowBattery)),
        expectEqual("lid closed: an unreadable battery level does not pause with no limit",
                    decide(settings(limit: .never), .battery(percent: nil)), .active),
        expectEqual("lid closed: the battery limit never applies on the charger",
                    decide(settings(limit: .thirty), .charger), .active),
        expectEqual("lid closed: fifty-nine idle seconds is active while working",
                    decide(settings(wake: .whileWorking), idle: 59), .active),
        expectEqual("lid closed: sixty idle seconds pauses while working",
                    decide(settings(wake: .whileWorking), idle: 60), .paused(.notWorking)),
        expectEqual("lid closed: until off ignores idle time", decide(settings(), idle: 10_000), .active),
        expectEqual("lid closed: the battery pause wins over the idle pause",
                    decide(settings(battery: false, wake: .whileWorking), onBattery, idle: 100), .paused(.onBattery)),
        expectEqual("lid closed: the idle grace is sixty seconds", LidClosed.idleGrace, 60),
    ]
}

func lidClosedStoredChecks() -> [Outcome] {
    [
        expectEqual("lid closed wake: default is until off", LidClosedWake.default, .untilOff),
        expectEqual("lid closed wake: nothing stored gives the default", LidClosedWake(stored: nil), .untilOff),
        expectEqual("lid closed wake: an unknown stored value gives the default",
                    LidClosedWake(stored: "sometimes"), .untilOff),
        expectEqual("lid closed wake: while working is read from its stored text",
                    LidClosedWake(stored: "whileWorking"), .whileWorking),
        expectEqual("lid closed wake: each wake round trips through its stored text",
                    LidClosedWake.allCases.map { LidClosedWake(stored: $0.rawValue) }, LidClosedWake.allCases),
        expectEqual("lid closed limit: default is twenty percent", LidClosedBatteryLimit.default, .twenty),
        expectEqual("lid closed limit: nothing stored gives the default", LidClosedBatteryLimit(stored: nil), .twenty),
        expectEqual("lid closed limit: an unknown stored number gives the default",
                    LidClosedBatteryLimit(stored: 15), .twenty),
        expectEqual("lid closed limit: never is stored as zero", LidClosedBatteryLimit(stored: 0), .never),
        expectEqual("lid closed limit: five is stored as five", LidClosedBatteryLimit(stored: 5), .five),
        expectEqual("lid closed limit: each limit round trips through its stored number",
                    LidClosedBatteryLimit.allCases.map { LidClosedBatteryLimit(stored: $0.rawValue) },
                    LidClosedBatteryLimit.allCases),
    ]
}

func lidClosedSleepEngageChecks() -> [Outcome] {
    let machine = LidClosedMachine(lidClosedAwake)
    var sleep = lidClosedSleepFor(machine)
    let first = sleep.apply(disable: true, sleepIfClosed: true)
    let firstCall = machine.calls.first
    _ = sleep.apply(disable: true, sleepIfClosed: true)

    let failing = LidClosedMachine(lidClosedAwake)
    failing.failing = true
    var failedSleep = lidClosedSleepFor(failing)
    let failedEngage = failedSleep.apply(disable: true, sleepIfClosed: true)
    let retried = failedSleep.apply(disable: false, sleepIfClosed: true)

    let byHand = LidClosedMachine(SleepState(sleepDisabled: true, lidClosed: false, lidCausesSleep: false))
    var handSleep = lidClosedSleepFor(byHand)
    let handOn = handSleep.apply(disable: true, sleepIfClosed: true)
    let handOff = handSleep.apply(disable: false, sleepIfClosed: true)

    let stays = LidClosedMachine(lidClosedAwake)
    stays.failing = true
    var engagedSleep = lidClosedSleepFor(stays, engaged: true)
    let engagedFailed = engagedSleep.apply(disable: true, sleepIfClosed: true)
    let engagedMarker = stays.persisted.last
    stays.failing = false
    let engagedRestored = engagedSleep.apply(disable: false, sleepIfClosed: true)

    return [
        expectEqual("lid closed apply: on runs the exact set 1 command", machine.lines, [lidClosedSet1]),
        expectEqual("lid closed apply: on reports success", first, true),
        expectEqual("lid closed apply: the set command has a five second timeout", firstCall?.timeout, 5),
        expectEqual("lid closed apply: the set command has an empty environment", firstCall?.environment, [:]),
        expectEqual("lid closed apply: the marker is persisted before set 1 runs",
                    machine.events, ["persist true", "run \(lidClosedSet1)"]),
        expectEqual("lid closed apply: applying on twice runs no second command", machine.lines, [lidClosedSet1]),
        expectEqual("lid closed apply: a failed set 1 returns false", failedEngage, false),
        expectEqual("lid closed apply: a failed set 1 clears the marker", failing.persisted, [true, false]),
        expectEqual("lid closed apply: after a failed set 1 turning off runs nothing", retried, true),
        expectEqual("lid closed apply: after a failed set 1 turning off sends no second command",
                    failing.lines, [lidClosedSet1]),
        expectEqual("lid closed apply: sleep disabled by hand is not claimed", handOn, true),
        expectEqual("lid closed apply: sleep disabled by hand writes no marker", byHand.persisted, []),
        expectEqual("lid closed apply: sleep disabled by hand runs no command", byHand.lines, []),
        expectEqual("lid closed apply: turning off after a hand setting runs nothing", handOff, true),
        expectEqual("lid closed apply: turning off after a hand setting still runs no command", byHand.lines, []),
        expectEqual("lid closed apply: a failed set 1 while engaged returns false", engagedFailed, false),
        expectEqual("lid closed apply: a failed set 1 while engaged keeps the marker true", engagedMarker, true),
        expectEqual("lid closed apply: after the runner recovers, turning off runs set 0",
                    stays.lines, [lidClosedSet1, lidClosedSet0]),
        expectEqual("lid closed apply: after the runner recovers, turning off succeeds", engagedRestored, true),
    ]
}

func lidClosedSleepRestoreChecks() -> [Outcome] {
    let machine = LidClosedMachine(lidClosedAwake)
    var sleep = lidClosedSleepFor(machine)
    _ = sleep.apply(disable: true, sleepIfClosed: true)
    let off = sleep.apply(disable: false, sleepIfClosed: true)

    let launch = LidClosedMachine(SleepState(sleepDisabled: true, lidClosed: false, lidCausesSleep: false))
    var relaunched = lidClosedSleepFor(launch, engaged: true)
    let restored = relaunched.apply(disable: false, sleepIfClosed: false)

    let failing = LidClosedMachine(SleepState(sleepDisabled: true, lidClosed: false, lidCausesSleep: false))
    failing.failing = true
    var stuck = lidClosedSleepFor(failing, engaged: true)
    let failedOff = stuck.apply(disable: false, sleepIfClosed: true)
    let failedPersist = failing.persisted
    failing.failing = false
    let retriedOff = stuck.apply(disable: false, sleepIfClosed: true)

    let reads = LidClosedMachine(lidClosedAwake)
    var readsAwake = lidClosedSleepFor(reads, engaged: true)
    let readsOff = readsAwake.apply(disable: false, sleepIfClosed: false)

    return [
        expectEqual("lid closed restore: turning off succeeds", off, true),
        expectEqual("lid closed restore: turning off runs the exact set 0 command",
                    machine.lines, [lidClosedSet1, lidClosedSet0]),
        expectEqual("lid closed restore: turning off persists the cleared marker", machine.persisted, [true, false]),
        expectEqual("lid closed restore: an engaged marker at launch restores sleep", restored, true),
        expectEqual("lid closed restore: the launch restore runs set 0", launch.lines, [lidClosedSet0]),
        expectEqual("lid closed restore: the launch restore clears the marker", launch.persisted, [false]),
        expectEqual("lid closed restore: a failed set 0 returns false", failedOff, false),
        expectEqual("lid closed restore: a failed set 0 keeps the marker", failedPersist, []),
        expectEqual("lid closed restore: a retry after a failed set 0 runs set 0 again",
                    failing.lines, [lidClosedSet0, lidClosedSet0]),
        expectEqual("lid closed restore: a retry after a failed set 0 succeeds", retriedOff, true),
        expectEqual("lid closed restore: a retry clears the marker", failing.persisted, [false]),
        expectEqual("lid closed restore: a state that reads awake still runs set 0 when engaged",
                    reads.lines, [lidClosedSet0]),
        expectEqual("lid closed restore: a state that reads awake still clears the marker",
                    reads.persisted, [false]),
        expectEqual("lid closed restore: a state that reads awake still succeeds", readsOff, true),
    ]
}

func lidClosedSleepNowChecks() -> [Outcome] {
    func restore(_ state: SleepState, sleepIfClosed: Bool, engaged: Bool = true) -> [String] {
        let machine = LidClosedMachine(state)
        var sleep = lidClosedSleepFor(machine, engaged: engaged)
        _ = sleep.apply(disable: false, sleepIfClosed: sleepIfClosed)
        return machine.lines
    }
    let openLid = SleepState(sleepDisabled: true, lidClosed: false, lidCausesSleep: true)
    let noSleepCause = SleepState(sleepDisabled: true, lidClosed: true, lidCausesSleep: false)

    let lagging = LidClosedMachine(lidClosedClosedLid)
    lagging.lagging = true
    var lagSleep = lidClosedSleepFor(lagging, engaged: true)
    _ = lagSleep.apply(disable: false, sleepIfClosed: true)
    let beforeSettle = lagging.lines
    lagging.state = SleepState(sleepDisabled: false, lidClosed: true, lidCausesSleep: true)
    _ = lagSleep.apply(disable: false, sleepIfClosed: true)
    let afterSettle = lagging.lines
    _ = lagSleep.apply(disable: false, sleepIfClosed: true)

    let cancelled = LidClosedMachine(lidClosedClosedLid)
    cancelled.lagging = true
    var cancelSleep = lidClosedSleepFor(cancelled, engaged: true)
    _ = cancelSleep.apply(disable: false, sleepIfClosed: true)
    _ = cancelSleep.apply(disable: true, sleepIfClosed: true)
    cancelled.state = SleepState(sleepDisabled: false, lidClosed: true, lidCausesSleep: true)
    _ = cancelSleep.apply(disable: false, sleepIfClosed: true)

    return [
        expectEqual("lid closed sleep now: runs after set 0 with the lid closed and causing sleep",
                    restore(lidClosedClosedLid, sleepIfClosed: true), [lidClosedSet0, lidClosedSleepNow]),
        expectEqual("lid closed sleep now: not when sleepIfClosed is false",
                    restore(lidClosedClosedLid, sleepIfClosed: false), [lidClosedSet0]),
        expectEqual("lid closed sleep now: not with the lid open", restore(openLid, sleepIfClosed: true), [lidClosedSet0]),
        expectEqual("lid closed sleep now: not when the lid does not cause sleep",
                    restore(noSleepCause, sleepIfClosed: true), [lidClosedSet0]),
        expectEqual("lid closed sleep now: not when never engaged",
                    restore(lidClosedClosedLid, sleepIfClosed: true, engaged: false), []),
        expectEqual("lid closed sleep now: a lagging restore does not run sleep now yet",
                    beforeSettle, [lidClosedSet0]),
        expectEqual("lid closed sleep now: runs once when the state reads awake",
                    afterSettle, [lidClosedSet0, lidClosedSleepNow]),
        expectEqual("lid closed sleep now: a third call runs nothing", lagging.lines, [lidClosedSet0, lidClosedSleepNow]),
        expectEqual("lid closed sleep now: turning on cancels the pending sleep",
                    cancelled.lines, [lidClosedSet0]),
    ]
}

func lidClosedSleepPermissionChecks() -> [Outcome] {
    let engagedAwake = LidClosedMachine(lidClosedAwake)
    let idleDisabled = LidClosedMachine(lidClosedClosedLid)
    let failing = LidClosedMachine(lidClosedAwake)
    failing.failing = true
    let unreadable = LidClosedMachine(lidClosedAwake)
    unreadable.readable = false
    let unreadableOnly = LidClosedMachine(lidClosedAwake)
    unreadableOnly.readable = false
    var unreadableSleep = lidClosedSleepFor(unreadableOnly)
    let unreadableApply = unreadableSleep.apply(disable: true, sleepIfClosed: true)
    return [
        expectEqual("lid closed permission: not engaged is permitted",
                    lidClosedSleepFor(idleDisabled).isPermitted(), true),
        expectEqual("lid closed permission: not engaged runs set 0 even when the state reads disabled",
                    idleDisabled.lines, [lidClosedSet0]),
        expectEqual("lid closed permission: engaged is permitted",
                    lidClosedSleepFor(engagedAwake, engaged: true).isPermitted(), true),
        expectEqual("lid closed permission: engaged runs set 1 even when the state reads awake",
                    engagedAwake.lines, [lidClosedSet1]),
        expectEqual("lid closed permission: a refused command is not permitted",
                    lidClosedSleepFor(failing).isPermitted(), false),
        expectEqual("lid closed permission: needs no state read", lidClosedSleepFor(unreadable).isPermitted(), true),
        expectEqual("lid closed apply: an unreadable state fails", unreadableApply, false),
        expectEqual("lid closed apply: an unreadable state runs no command on apply", unreadableOnly.lines, []),
    ]
}

func lidClosedSetupChecks() -> [Outcome] {
    let rule = "bernardo ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1"
    let refused = ["ALL", "two words", "quo\"te", "new\nline", "trailing\n", "", "-dash", "it's"]
    let script = """
    set -e
    t=$(/usr/bin/mktemp)
    trap '/bin/rm -f "$t"' EXIT
    /usr/bin/printf '%s\\n' '\(rule)' > "$t"
    /usr/sbin/visudo -cf "$t"
    /usr/bin/install -o root -g wheel -m 0440 "$t" /etc/sudoers.d/agentic-lid-closed
    """
    let osascriptArguments = [
        "-e", "on run argv",
        "-e", "do shell script (item 1 of argv) with prompt (item 2 of argv) with administrator privileges",
        "-e", "end run",
        script, "Prompt text",
    ]
    let accepting = BkfRecorder { _ in ProcessResult(status: 0, stdout: "", stderr: "") }
    let accepted = LidClosedSetup.install(user: "bernardo", prompt: "Prompt text", runner: accepting)
    let refusing = BkfRecorder { _ in ProcessResult(status: 1, stdout: "", stderr: "") }
    let declined = LidClosedSetup.install(user: "bernardo", prompt: "Prompt text", runner: refusing)
    let refusedRunner = BkfRecorder()
    let refusedUser = LidClosedSetup.install(user: "ALL", prompt: "Prompt text", runner: refusedRunner)
    let call = accepting.calls.first
    let lines = script.split(separator: "\n").map(String.init)
    let validateLine = lines.firstIndex { $0.contains("/usr/sbin/visudo -cf") }
    let installLine = lines.firstIndex { $0.contains("/usr/bin/install") }
    return [
        expectEqual("lid closed setup: the rule is exact", LidClosedSetup.rule(user: "bernardo"), rule),
        expectEqual("lid closed setup: the sudoers path is exact",
                    LidClosedSetup.sudoersPath, "/etc/sudoers.d/agentic-lid-closed"),
        expectEqual("lid closed setup: refused names give no rule",
                    refused.map { LidClosedSetup.rule(user: $0) }, Array(repeating: nil, count: refused.count)),
        expectEqual("lid closed setup: refused names give no script", LidClosedSetup.script(user: "ALL"), nil),
        expectEqual("lid closed setup: the script is exact", LidClosedSetup.script(user: "bernardo"), script),
        expect("lid closed setup: the script validates before it installs",
               (validateLine ?? Int.max) < (installLine ?? Int.min)),
        expectEqual("lid closed setup: osascript gets the script and prompt as arguments",
                    call?.arguments, osascriptArguments),
        expectEqual("lid closed setup: osascript runs from its system path",
                    call?.executable, URL(fileURLWithPath: "/usr/bin/osascript")),
        expectEqual("lid closed setup: osascript has a 180 second timeout", call?.timeout, 180),
        expectEqual("lid closed setup: osascript has an empty environment", call?.environment, [:]),
        expectEqual("lid closed setup: a successful install reports true", accepted, true),
        expectEqual("lid closed setup: a declined install reports false", declined, false),
        expectEqual("lid closed setup: a refused user name runs nothing", refusedRunner.calls.count, 0),
        expectEqual("lid closed setup: a refused user name reports false", refusedUser, false),
    ]
}

func lidClosedVisudoChecks() throws -> [Outcome] {
    try withSandbox { root in
        let visudo = URL(fileURLWithPath: "/usr/sbin/visudo")
        func validate(_ text: String) throws -> Int32 {
            let file = root.appendingPathComponent(UUID().uuidString)
            try write(file, text)
            return try FoundationProcessRunner().run(
                visudo, arguments: ["-cf", file.path], environment: [:], timeout: 5
            ).status
        }
        let rule = LidClosedSetup.rule(user: "bernardo") ?? ""
        let accepted = try validate(rule + "\n")
        let rejected = try validate("bernardo ALL=(root) NOPASSWD pmset\n")
        return [
            expectEqual("lid closed setup: visudo accepts the generated rule", accepted, 0),
            expectEqual("lid closed setup: visudo rejects malformed sudoers text", rejected != 0, true),
        ]
    }
}

