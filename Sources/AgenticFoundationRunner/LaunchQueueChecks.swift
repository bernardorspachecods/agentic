import Foundation
import AgenticCore

@MainActor
final class LaunchProbe {
    var events: [String] = []

    func log(_ event: String) {
        events.append(event)
    }
}

@MainActor
func launchQueueChecks() async throws -> [Outcome] {
    var outcomes: [Outcome] = []

    let returnQueue = LaunchQueue()
    let returnProbe = LaunchProbe()
    let (returnHold, returnRelease) = AsyncStream<Void>.makeStream()
    let returning = Task {
        let value = try await returnQueue.run({ 7 }, followUp: { _ in
            for await _ in returnHold { break }
            returnProbe.log("follow-end")
        })
        returnProbe.log("returned")
        return value
    }
    for _ in 0..<50 { await Task.yield() }
    outcomes.append(expect("launch queue: run returns while followUp is still suspended",
                           returnProbe.events.contains("returned"),
                           "run had not returned while followUp was held"))
    outcomes.append(expect("launch queue: followUp has not ended when run returns",
                           !returnProbe.events.contains("follow-end"),
                           "followUp ended before run returned"))
    returnRelease.finish()
    outcomes.append(expectEqual("launch queue: run returns the launch outcome",
                                try await returning.value, 7))

    let orderQueue = LaunchQueue()
    let orderProbe = LaunchProbe()
    let (orderHold, orderRelease) = AsyncStream<Void>.makeStream()
    let first = Task {
        try await orderQueue.run({
            orderProbe.log("launch-1")
            return 1
        }, followUp: { _ in
            orderProbe.log("follow-1-start")
            for await _ in orderHold { break }
            orderProbe.log("follow-1-end")
        })
    }
    let second = Task {
        try await orderQueue.run({
            orderProbe.log("launch-2")
            return 2
        }, followUp: { _ in
            orderProbe.log("follow-2")
        })
    }
    for _ in 0..<50 { await Task.yield() }
    outcomes.append(expect("launch queue: second launch waits while first followUp is suspended",
                           !orderProbe.events.contains("launch-2"),
                           "events were \(orderProbe.events)"))
    orderRelease.finish()
    _ = try await first.value
    _ = try await second.value
    outcomes.append(expectEqual("launch queue: second launch starts after first followUp ends",
                                orderProbe.events,
                                ["launch-1", "follow-1-start", "follow-1-end", "launch-2", "follow-2"]))

    let failureQueue = LaunchQueue()
    let failureProbe = LaunchProbe()
    let failed = await failureResult(failureQueue) {
        failureProbe.log("launch-bad")
        throw CheckFailure(message: "launch refused")
    } followUp: { _ in
        failureProbe.log("follow-bad")
    }
    outcomes.append(expect("launch queue: failed launch throws to its caller", failed, "returned normally"))
    _ = try await failureQueue.run({
        failureProbe.log("launch-next")
        return 3
    }, followUp: { _ in
        failureProbe.log("follow-next")
    })
    _ = try await failureQueue.run({
        failureProbe.log("launch-after")
        return 4
    }, followUp: { _ in })
    outcomes.append(expectEqual("launch queue: failed launch runs no followUp and the next launch runs",
                                failureProbe.events,
                                ["launch-bad", "launch-next", "follow-next", "launch-after"]))
    return outcomes
}

@MainActor
private func failureResult(
    _ queue: LaunchQueue,
    _ launch: @escaping @MainActor () async throws -> Int,
    followUp: @escaping @MainActor (Int) async -> Void
) async -> Bool {
    do {
        _ = try await queue.run(launch, followUp: followUp)
        return false
    } catch {
        return true
    }
}
