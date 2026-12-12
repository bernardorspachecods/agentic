import Foundation
import AgenticCore

func bkfProcessChecks() throws -> [Outcome] {
    try withSandbox { base in
        let script = base.appendingPathComponent("bkf")
        try write(script, """
        #!/bin/sh
        if [ "$1 $2 $3" != "launch --session-name --dir" ]; then echo "bkf launch: wrong arguments" 1>&2; exit 2; fi
        echo agentic-sample
        """)
        let refusing = base.appendingPathComponent("bkf-refusing")
        try write(refusing, "#!/bin/sh\necho 'bkf launch: not a repository' 1>&2\nexit 1\n")
        for file in [script, refusing] {
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
        }
        let environment: @Sendable () -> [String: String] = { ["PATH": "/usr/bin:/bin"] }
        let client = BkfClient(locate: { script }, runner: FoundationProcessRunner(), timeout: 10,
                               path: { "/usr/bin:/bin" }, environment: environment)
        let refusingClient = BkfClient(locate: { refusing }, runner: FoundationProcessRunner(), timeout: 10,
                                       path: { "/usr/bin:/bin" }, environment: environment)
        return [
            expectEqual("bkf process: the real process prints the session name",
                        try client.sessionName(forRepoAt: base.path), "agentic-sample"),
            expectError("bkf process: a real refusal keeps its standard error line",
                        BkfError.refused("not a repository")) {
                try refusingClient.sessionName(forRepoAt: base.path)
            },
        ]
    }
}
