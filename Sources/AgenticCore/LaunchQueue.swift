import Foundation

@MainActor
public final class LaunchQueue {
    private var tail: Task<Void, Never>?

    public init() {}

    public func run<Outcome: Sendable>(
        _ launch: @escaping @MainActor () async throws -> Outcome,
        followUp: @escaping @MainActor (Outcome) async -> Void
    ) async throws -> Outcome {
        let previous = tail
        let launched = Task {
            await previous?.value
            return try await launch()
        }
        tail = Task {
            if let outcome = try? await launched.value {
                await followUp(outcome)
            }
        }
        return try await launched.value
    }
}
