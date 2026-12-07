//
//  TestFakes.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Foundation
import os
@testable import CurrencyRateApp

// Deterministic Wall Clock

final class FakeWallClock: WallClock, Sendable {
    private let state: OSAllocatedUnfairLock<Date>

    init(initialDate: Date = Date(timeIntervalSince1970: 1_700_000_000)) {
        self.state = OSAllocatedUnfairLock(initialState: initialDate)
    }

    func now() -> Date {
        state.withLock { $0 }
    }

    func advance(by seconds: TimeInterval) {
        state.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}

// Concurrency Gate (Proves Two `async let` Calls Start Together)

actor AsyncBarrier {
    private let expectedCount: Int
    private var arrivedCount = 0
    private var continuations: [CheckedContinuation<Void, Never>] = [] // Fixed `>` and `=`

    init(expectedCount: Int) {
        self.expectedCount = expectedCount
    }

    func arriveAndWait() async {
        arrivedCount += 1 // Fixed `arrivedCount`
        if arrivedCount >= expectedCount {
            let waiting = continuations
            continuations.removeAll()
            waiting.forEach { $0.resume() }
            return
        }

        await withCheckedContinuation { continuation in
            continuations.append(continuation)
        }
    }
}

actor FakeSleeper: Sleeper {
    private(set) var recordedDurations: [Duration] = []
    private var shouldSuspend: Bool
    private var pendingPermits = 0
    private var pending: [(id: UUID, continuation: CheckedContinuation<Void, Error>)] = []

    init(shouldSuspend: Bool = false) {
        self.shouldSuspend = shouldSuspend
    }

    func sleep(for duration: Duration) async throws {
        recordedDurations.append(duration)
        try Task.checkCancellation()

        guard shouldSuspend else { return }

        // If `resumeNext()` was already called before we arrived, continue immediately!
        if pendingPermits > 0 {
            pendingPermits -= 1
            return
        }

        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                pending.append((id: id, continuation: continuation))
            }
        } onCancel: {
            Task {
                await self.cancelPending(id: id)
            }
        }
    }

    func resumeNext() {
        if !pending.isEmpty {
            let next = pending.removeFirst()
            next.continuation.resume()
        } else {
            // Bank a permit so the next `sleep(...)` doesn't deadlock!
            pendingPermits += 1
        }
    }

    private func cancelPending(id: UUID) {
        guard let index = pending.firstIndex(where: { $0.id == id }) else { return }
        let item = pending.remove(at: index)
        item.continuation.resume(throwing: CancellationError())
    }
}
