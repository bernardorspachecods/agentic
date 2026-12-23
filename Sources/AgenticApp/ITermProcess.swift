import AgenticCore
import Darwin

enum ITermProcess {
    static var pid: pid_t? {
        ProcessTable.pid(whoseExecutableEndsWith: "/Contents/MacOS/iTerm2")
    }
}
