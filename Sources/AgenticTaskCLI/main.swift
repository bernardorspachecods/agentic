import Foundation
import AgenticCore

// The `agentic-task` command: collects the process's input, runs the Core command and prints its result.
let result = TaskCLI.run(
    arguments: Array(CommandLine.arguments.dropFirst()),
    environment: ProcessInfo.processInfo.environment,
    currentDirectory: FileManager.default.currentDirectoryPath,
    runner: FoundationProcessRunner(),
    git: URL(fileURLWithPath: "/usr/bin/git"),
    now: Date()
)
FileHandle.standardOutput.write(Data(result.stdout.utf8))
FileHandle.standardError.write(Data(result.stderr.utf8))
exit(result.exitCode)
