import Foundation
import AgenticCore

func devlabLightsChecks() -> [Outcome] {
    let homelab = URL(fileURLWithPath: "/Sample/bin/homelab")
    func answering(_ status: Int32, _ stdout: String) -> CodexBarRecorder {
        CodexBarRecorder { ProcessResult(status: status, stdout: stdout, stderr: "") }
    }
    func read(_ recorder: CodexBarRecorder) -> Result<DevlabLightsState, DevlabLightsError> {
        DevlabLights(executable: homelab, runner: recorder).read()
    }
    let recorder = answering(0, "off\n")
    let lights = DevlabLights(executable: homelab, runner: recorder)
    let answers = [lights.read(), lights.set(on: true), lights.set(on: false)]
    let unused = answering(0, "on\n")
    return [
        expectEqual("devlab lights: reading and switching ask homelab, with a 20 second timeout", recorder.calls,
                    ["status", "on", "off"].map { .init(executable: homelab, arguments: ["lights", $0], timeout: 20) }),
        expectEqual("devlab lights: the state is what homelab printed, not what was asked",
                    answers, [.success(.off), .success(.off), .success(.off)]),
        expectEqual("devlab lights: on is read", read(answering(0, "on\n")), .success(.on)),
        expectEqual("devlab lights: lights nobody has set look on",
                    [DevlabLightsState.on, .off, .unknown].map(\.looksOn), [true, false, true]),
        expectEqual("devlab lights: status 3 means devlab does not answer", read(answering(3, "")), .failure(.noAnswer)),
        expectEqual("devlab lights: a timeout means devlab does not answer",
                    read(CodexBarRecorder { throw ProcessTimedOut() }), .failure(.noAnswer)),
        expectEqual("devlab lights: any other status is a failure", read(answering(5, "")), .failure(.failed)),
        expectEqual("devlab lights: unknown words are a failure", read(answering(0, "dim\n")), .failure(.failed)),
        expectEqual("devlab lights: without homelab nothing runs",
                    DevlabLights(executable: nil, runner: unused).read(), .failure(.homelabNotFound)),
        expectEqual("devlab lights: without homelab there is no call", unused.calls.count, 0),
    ]
}
