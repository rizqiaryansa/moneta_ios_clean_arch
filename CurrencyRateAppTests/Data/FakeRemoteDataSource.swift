//
//  FakeRemoteDaraSource.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Testing
@testable import CurrencyRateApp

actor FakeRemoteDataSource: CurrencyRateRemoteDataSource {
    private var currenciesResult: Result<[String: String], Error>
    private var ratesResult: Result<[String: Double], Error>
    private let delayBeforeReturn: Duration?
    private let barrier: AsyncBarrier?

    private(set) var currencyListCalls = 0
    private(set) var currencyRateCalls = 0

    init(
        currenciesResult: Result<[String: String], Error>,
        ratesResult: Result<[String: Double], Error>,
        delayBeforeReturn: Duration? = nil,
        barrier: AsyncBarrier? = nil
    ) {
        self.currenciesResult = currenciesResult
        self.ratesResult = ratesResult
        self.delayBeforeReturn = delayBeforeReturn
        self.barrier = barrier
    }

    func setCurrenciesResult(_ result: Result<[String: String], Error>) {
        currenciesResult = result
    }

    func setRatesResult(_ result: Result<[String: Double], Error>) {
        ratesResult = result
    }

    func getCurrencyList() async throws -> [String: String] {
        currencyListCalls += 1
        if let barrier {
            await barrier.arriveAndWait()
        }
        if let delayBeforeReturn {
            try await Task.sleep(for: delayBeforeReturn)
        }
        return try currenciesResult.get()
    }

    func getCurrencyRateList() async throws -> [String: Double] {
        currencyRateCalls += 1
        if let barrier {
            await barrier.arriveAndWait()
        }
        if let delayBeforeReturn {
            try await Task.sleep(for: delayBeforeReturn)
        }
        return try ratesResult.get()
    }
}
