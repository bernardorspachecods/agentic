import AgenticCore
import Foundation

func processTableChecks() -> [Outcome] {
    let own = Bundle.main.executableURL?.resolvingSymlinksInPath().path ?? ""
    return [
        expectEqual("process table: a running program is found by the end of its path",
                    ProcessTable.pid(whoseExecutableEndsWith: own), getpid()),
        expectEqual("process table: a program that is not running has no pid",
                    ProcessTable.pid(whoseExecutableEndsWith: "/\(UUID().uuidString)"), nil),
    ]
}
