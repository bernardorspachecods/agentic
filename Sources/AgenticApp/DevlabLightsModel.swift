import AgenticCore
import Foundation
import Observation

@MainActor
@Observable
final class DevlabLightsModel {
    private(set) var state: DevlabLightsState?
    private(set) var failure: DevlabLightsError?
    private(set) var isBusy = false

    func refresh() {
        ask { $0.read() }
    }

    func setOn(_ on: Bool) {
        guard BuildChannel.current.switchesDevlabLights else {
            state = on ? .on : .off
            return
        }
        ask { $0.set(on: on) }
    }

    private func ask(
        _ request: @escaping @Sendable (DevlabLights) -> Result<DevlabLightsState, DevlabLightsError>
    ) {
        guard !isBusy else { return }
        isBusy = true
        Task {
            let result = await Self.inBackground(request)
            isBusy = false
            switch result {
            case .success(let fresh):
                state = fresh
                failure = nil
            case .failure(let reason):
                failure = reason
            }
        }
    }

    private nonisolated static func inBackground(
        _ request: @escaping @Sendable (DevlabLights) -> Result<DevlabLightsState, DevlabLightsError>
    ) async -> Result<DevlabLightsState, DevlabLightsError> {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let homelab = ExecutableFile.first(in: DevlabLights.homelabCandidates())
                continuation.resume(returning: request(DevlabLights(executable: homelab)))
            }
        }
    }
}
