import Foundation
import AgenticCore

private func keepAwakeTask(_ id: String, status: TaskStatus) -> TaskCard {
    TaskCard(id: id, repoID: "repo-a", title: id, status: status,
             created: Date(timeIntervalSince1970: 0), updated: Date(timeIntervalSince1970: 0))
}

/// The rule: every mode against zero, one and several working tasks, and a negative count.
func keepAwakeDecisionChecks() -> [Outcome] {
    func awake(_ mode: KeepAwakeMode, _ working: Int) -> Bool {
        KeepAwake.isAwake(mode: mode, workingCount: working)
    }
    return [
        expectEqual("keep awake: never is off with no working task", awake(.never, 0), false),
        expectEqual("keep awake: never is off with working tasks", awake(.never, 3), false),
        expectEqual("keep awake: always is on with no working task", awake(.always, 0), true),
        expectEqual("keep awake: always is on with working tasks", awake(.always, 3), true),
        expectEqual("keep awake: while working is off with no working task", awake(.whileWorking, 0), false),
        expectEqual("keep awake: while working is on with one working task", awake(.whileWorking, 1), true),
        expectEqual("keep awake: while working is on with several working tasks", awake(.whileWorking, 5), true),
        expectEqual("keep awake: a negative count never holds while working", awake(.whileWorking, -1), false),
        expectEqual("keep awake: only while working reads the tasks",
                    KeepAwakeMode.allCases.filter(\.readsTasks), [.whileWorking]),
    ]
}

/// The mode: its default, its stored text, the round trip, and the fallback for a bad stored value.
func keepAwakeModeChecks() -> [Outcome] {
    [
        expectEqual("keep awake mode: default is never", KeepAwakeMode.default, .never),
        expectEqual("keep awake mode: nothing stored gives the default", KeepAwakeMode(stored: nil), .never),
        expectEqual("keep awake mode: an unknown stored value gives the default",
                    KeepAwakeMode(stored: "sometimes"), .never),
        expectEqual("keep awake mode: an empty stored value gives the default",
                    KeepAwakeMode(stored: ""), .never),
        expectEqual("keep awake mode: always is read from its stored text",
                    KeepAwakeMode(stored: "always"), .always),
        expectEqual("keep awake mode: while working is read from its stored text",
                    KeepAwakeMode(stored: "whileWorking"), .whileWorking),
        expectEqual("keep awake mode: each mode round trips through its stored text",
                    KeepAwakeMode.allCases.map { KeepAwakeMode(stored: $0.storageValue) },
                    KeepAwakeMode.allCases),
        expectEqual("keep awake mode: the three stored values differ",
                    Set(KeepAwakeMode.allCases.map(\.storageValue)).count, 3),
    ]
}

/// The scope: its default, its stored text, the round trip, and the fallback for a bad stored value.
func keepAwakeScopeChecks() -> [Outcome] {
    [
        expectEqual("keep awake scope: default is Mac only", KeepAwakeScope.default, .macOnly),
        expectEqual("keep awake scope: nothing stored gives the default", KeepAwakeScope(stored: nil), .macOnly),
        expectEqual("keep awake scope: an unknown stored value gives the default",
                    KeepAwakeScope(stored: "lidOpen"), .macOnly),
        expectEqual("keep awake scope: an empty stored value gives the default",
                    KeepAwakeScope(stored: ""), .macOnly),
        expectEqual("keep awake scope: Mac and display is read from its stored text",
                    KeepAwakeScope(stored: "macAndDisplay"), .macAndDisplay),
        expectEqual("keep awake scope: Mac only is read from its stored text",
                    KeepAwakeScope(stored: "macOnly"), .macOnly),
        expectEqual("keep awake scope: each scope round trips through its stored text",
                    KeepAwakeScope.allCases.map { KeepAwakeScope(stored: $0.storageValue) },
                    KeepAwakeScope.allCases),
        expectEqual("keep awake scope: the two stored values differ",
                    Set(KeepAwakeScope.allCases.map(\.storageValue)).count, 2),
    ]
}

/// The working count: only tasks in the Working column count, whatever the other columns hold.
func keepAwakeWorkingCountChecks() -> [Outcome] {
    let mixed = [
        keepAwakeTask("a", status: .todo),
        keepAwakeTask("b", status: .working),
        keepAwakeTask("c", status: .review),
        keepAwakeTask("d", status: .done),
        keepAwakeTask("e", status: .working),
    ]
    return [
        expectEqual("keep awake count: no tasks is zero", KeepAwake.workingCount([]), 0),
        expectEqual("keep awake count: todo, review and done tasks do not count",
                    KeepAwake.workingCount(mixed.filter { $0.status != .working }), 0),
        expectEqual("keep awake count: each working task counts once", KeepAwake.workingCount(mixed), 2),
        expectEqual("keep awake count: one working task among others counts as one",
                    KeepAwake.workingCount([keepAwakeTask("f", status: .done), keepAwakeTask("g", status: .working)]), 1),
    ]
}
