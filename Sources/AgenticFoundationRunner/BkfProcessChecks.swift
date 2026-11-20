import Foundation
import AgenticCore

/// The real process path: a fake `bkf` shell script in a sandbox folder, run through
/// `FoundationProcessRunner`. It checks its own arguments and prints a canned listing, and a second
/// fake refuses on standard error. The user's `bkf` and store are never run or read.
func bkfProcessChecks() throws -> [Outcome] {
    try withSandbox { base in
        let listingFile = base.appendingPathComponent("listing.json")
        try write(listingFile, bkfListingJSON(generation: 4, store: base.path, tasks: [bkfTaskJSON()]))
        let script = base.appendingPathComponent("bkf")
        try write(script, """
        #!/bin/sh
        if [ "$1 $2 $3" != "task list --json" ]; then echo "bkf task: wrong arguments" 1>&2; exit 2; fi
        cat '\(listingFile.path)'
        """)
        let refusing = base.appendingPathComponent("bkf-refusing")
        try write(refusing, "#!/bin/sh\necho 'bkf task: no store here' 1>&2\nexit 1\n")
        for file in [script, refusing] {
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
        let environment: @Sendable () -> [String: String] = { ["PATH": "/usr/bin:/bin"] }
        let client = BkfClient(locate: { script }, runner: FoundationProcessRunner(), timeout: 10,
                               path: { "/usr/bin:/bin" }, environment: environment)
        let refusingClient = BkfClient(locate: { refusing }, runner: FoundationProcessRunner(), timeout: 10,
                                       path: { "/usr/bin:/bin" }, environment: environment)
        let listing = try client.list()
        return [
            expectEqual("bkf process: the real process prints the canned listing", listing.generation, 4),
            expectEqual("bkf process: the canned task arrives decoded", listing.tasks.first?.id, "t-001"),
            expectError("bkf process: a real refusal keeps its standard error line",
                        BkfError.refused("no store here")) {
                try refusingClient.list()
            },
        ]
    }
}
