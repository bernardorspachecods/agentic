import Foundation

public enum DevlabLightsState: String, Equatable, Sendable {
    case on
    case off
    case unknown

    public var looksOn: Bool { self != .off }
}

public enum DevlabLightsError: Error, Equatable, Sendable {
    case homelabNotFound
    case noAnswer
    case failed
}

public struct DevlabLights: Sendable {
    static let timeout: TimeInterval = 20
    static let noAnswerStatus: Int32 = 3

    private let executable: URL?
    private let runner: any ProcessRunning

    public init(executable: URL?, runner: any ProcessRunning = FoundationProcessRunner()) {
        self.executable = executable
        self.runner = runner
    }

    public static func homelabCandidates(home: String = NSHomeDirectory()) -> [String] {
        ExecutableFile.installCandidates("homelab", home: home)
    }

    public func read() -> Result<DevlabLightsState, DevlabLightsError> {
        ask("status")
    }

    public func set(on: Bool) -> Result<DevlabLightsState, DevlabLightsError> {
        ask(on ? "on" : "off")
    }

    private func ask(_ action: String) -> Result<DevlabLightsState, DevlabLightsError> {
        guard let executable else { return .failure(.homelabNotFound) }
        let result: ProcessResult
        do {
            result = try runner.run(
                executable,
                arguments: ["lights", action],
                environment: ProcessInfo.processInfo.environment,
                timeout: Self.timeout
            )
        } catch is ProcessTimedOut {
            return .failure(.noAnswer)
        } catch {
            return .failure(.failed)
        }
        guard result.status == 0 else {
            return .failure(result.status == Self.noAnswerStatus ? .noAnswer : .failed)
        }
        let printed = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return DevlabLightsState(rawValue: printed).map(Result.success) ?? .failure(.failed)
    }
}
