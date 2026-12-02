//
//  Sleeper.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

// Injectable async sleeper for deterministic debounce testing
// Replaces hardcoded `Flow.debounce(300)` delays like in Android.

protocol Sleeper: Sendable {
    func sleep(for duration: Duration) async throws
}

//Automatically throws `CancellationError` if the enclosing `Task` is cancelled.
struct SystemSleeper: Sleeper {
    func sleep(for duration: Duration) async throws {
        try await Task.sleep(for: duration)
    }
}
