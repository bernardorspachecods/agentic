import Darwin

public enum ProcessTable {
    public static func pid(whoseExecutableEndsWith suffix: String) -> pid_t? {
        userProcesses().first { executablePath(of: $0)?.hasSuffix(suffix) == true }
    }

    static func executablePath(of pid: pid_t) -> String? {
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return String(decoding: buffer[..<Int(length)], as: UTF8.self)
    }

    private static func userProcesses() -> [pid_t] {
        let kind = UInt32(PROC_UID_ONLY)
        let expected = proc_listpids(kind, getuid(), nil, 0)
        guard expected > 0 else { return [] }
        let size = MemoryLayout<pid_t>.stride
        var pids = [pid_t](repeating: 0, count: Int(expected) / size)
        let written = proc_listpids(kind, getuid(), &pids, expected)
        return pids.prefix(max(Int(written), 0) / size).filter { $0 > 0 }
    }
}
