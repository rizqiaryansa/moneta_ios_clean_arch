//
//  CurrencyRateRepositoryTests.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Foundation
import SwiftData
import Testing
@testable import CurrencyRateApp

@Suite("Repository SSOT, 30-Min TTL & Re-entrancy Parity")
struct CurrencyRateRepositoryTests {

    @Test("Cache stays fresh below 30 min (1799s) and expires at exact 30 min (1800s)")
    func enforcesExact30MinuteTTLBoundary() async throws {
        let clock = FakeWallClock()
        let remote = FakeRemoteDataSource(
            currenciesResult: .success(["usd": "US Dollar"]),
            ratesResult: .success(["USD": 1.0])
        )
        let container = try CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let local = SwiftDataCurrencyLocalDataSource(modelContainer: container)
        let repository = CurrencyRateRepositoryImpl(
            remoteDataSource: remote,
            localDataSource: local,
            clock: clock
        )

        // 1. Cold cache -> fetches from remote and stores timestamp at t = 0
        let first = try await repository.getCurrencies()
        #expect(first == [Currency(code: "USD", name: "US Dollar")])
        #expect(await remote.currencyListCalls == 1)

        // 2. Advance to 29m 59s (1799s) -> still fresh! No second remote call.
        clock.advance(by: 1799)
        await remote.setCurrenciesResult(.success(["USD": "Updated Dollar"]))
        let cached = try await repository.getCurrencies()
        #expect(cached == [Currency(code: "USD", name: "US Dollar")])
        #expect(await remote.currencyListCalls == 1)

        // 3. Advance 1 more second to exact 30m (1800s) -> expired! Refreshes from remote.
        clock.advance(by: 1)
        let refreshed = try await repository.getCurrencies()
        #expect(refreshed == [Currency(code: "USD", name: "Updated Dollar")])
        #expect(await remote.currencyListCalls == 2)
    }

    @Test("Returns stale cache on refresh error, but throws when cache is empty")
    func fallsBackToStaleCacheWhenNonEmptyAndThrowsWhenEmpty() async throws {
        let clock = FakeWallClock()
        let remote = FakeRemoteDataSource(
            currenciesResult: .failure(NetworkError.httpStatus(503)),
            ratesResult: .success(["USD": 1.0])
        )
        let container = try CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let local = SwiftDataCurrencyLocalDataSource(modelContainer: container)
        let repository = CurrencyRateRepositoryImpl(
            remoteDataSource: remote,
            localDataSource: local,
            clock: clock
        )

        // Empty cache + failing remote -> propagates error
        await #expect(throws: NetworkError.httpStatus(503)) {
            try await repository.getCurrencies()
        }

        // Seed rates cache, expire it, then fail remote -> returns stale rates!
        let initialRates = try await repository.getExchangeRates()
        #expect(initialRates == [ExchangeRate(targetCurrencyCode: "USD", rate: 1.0)])

        clock.advance(by: 1800)
        await remote.setRatesResult(.failure(NetworkError.httpStatus(503)))

        let staleRates = try await repository.getExchangeRates()
        #expect(staleRates == [ExchangeRate(targetCurrencyCode: "USD", rate: 1.0)])
    }

    @Test("Propagates cancellation instead of falling back to stale cache")
    func propagatesCancellationEvenWhenStaleCacheExists() async throws {
        let clock = FakeWallClock()
        let remote = FakeRemoteDataSource(
            currenciesResult: .success(["USD": "US Dollar"]),
            ratesResult: .success(["USD": 1.0])
        )
        let container = try CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let local = SwiftDataCurrencyLocalDataSource(modelContainer: container)
        let repository = CurrencyRateRepositoryImpl(
            remoteDataSource: remote,
            localDataSource: local,
            clock: clock
        )

        // Seed cache, then expire it
        _ = try await repository.getCurrencies()
        clock.advance(by: 1800)

        // URLError.cancelled must NOT fall back to stale cache
        await remote.setCurrenciesResult(.failure(URLError(.cancelled)))
        await #expect(throws: URLError(.cancelled)) {
            try await repository.getCurrencies()
        }

        // CancellationError must NOT fall back to stale cache
        await remote.setCurrenciesResult(.failure(CancellationError()))
        await #expect(throws: CancellationError.self) {
            try await repository.getCurrencies()
        }
    }

    @Test("Coalesces concurrent calls to the same endpoint into one remote fetch")
    func coalescesConcurrentCurrencyRefreshes() async throws {
        let clock = FakeWallClock()
        let remote = FakeRemoteDataSource(
            currenciesResult: .success(["USD": "US Dollar"]),
            ratesResult: .success(["USD": 1.0]),
            delayBeforeReturn: .milliseconds(30)
        )
        let container = try CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let local = SwiftDataCurrencyLocalDataSource(modelContainer: container)
        let repository = CurrencyRateRepositoryImpl(
            remoteDataSource: remote,
            localDataSource: local,
            clock: clock
        )

        async let firstCall = repository.getCurrencies()
        async let secondCall = repository.getCurrencies()
        let (first, second) = try await (firstCall, secondCall)

        #expect(first == second)
        #expect(await remote.currencyListCalls == 1)
    }

    @Test("Refreshes currencies and exchange rates independently without blocking each other")
    func refreshesCurrenciesAndRatesIndependently() async throws {
        let barrier = AsyncBarrier(expectedCount: 2)
        let clock = FakeWallClock()
        let remote = FakeRemoteDataSource(
            currenciesResult: .success(["USD": "US Dollar"]),
            ratesResult: .success(["USD": 1.0]),
            barrier: barrier
        )
        let container = try CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
        let local = SwiftDataCurrencyLocalDataSource(modelContainer: container)
        let repository = CurrencyRateRepositoryImpl(
            remoteDataSource: remote,
            localDataSource: local,
            clock: clock
        )

        async let currencies = repository.getCurrencies()
        async let rates = repository.getExchangeRates()
        let (c, r) = try await (currencies, rates)

        #expect(c.count == 1)
        #expect(r.count == 1)
    }

    @Test("Persists cached snapshot across SwiftData container reopen on disk")
    func persistsSnapshotAcrossStoreReopen() async throws {
        let storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("CurrencyRateTest-\(UUID().uuidString).sqlite")

        defer {
            try? FileManager.default.removeItem(at: storeURL)
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-wal"))
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + "-shm"))
        }

        let clock = FakeWallClock()

        // fetch and persist to temporary SQLite file
        do {
            let remote1 = FakeRemoteDataSource(
                currenciesResult: .success(["SGD": "Singapore Dollar"]),
                ratesResult: .success(["SGD": 1.26])
            )
            let container1 = try CurrencyModelContainerFactory.makeContainer(url: storeURL)
            let local1 = SwiftDataCurrencyLocalDataSource(modelContainer: container1)
            let repo1 = CurrencyRateRepositoryImpl(
                remoteDataSource: remote1,
                localDataSource: local1,
                clock: clock
            )
            let saved = try await repo1.getCurrencies()
            #expect(saved == [Currency(code: "SGD", name: "Singapore Dollar")])
        }

        // reopen SAME SQLite file with a failing remote -> loads cleanly from disk!
        clock.advance(by: 60)
        let failingRemote = FakeRemoteDataSource(
            currenciesResult: .failure(NetworkError.httpStatus(500)),
            ratesResult: .failure(NetworkError.httpStatus(500))
        )
        let container2 = try CurrencyModelContainerFactory.makeContainer(url: storeURL)
        let local2 = SwiftDataCurrencyLocalDataSource(modelContainer: container2)
        let repo2 = CurrencyRateRepositoryImpl(
            remoteDataSource: failingRemote,
            localDataSource: local2,
            clock: clock
        )

        let reopened = try await repo2.getCurrencies()
        #expect(reopened == [Currency(code: "SGD", name: "Singapore Dollar")])
        #expect(await failingRemote.currencyListCalls == 0)
    }
}
