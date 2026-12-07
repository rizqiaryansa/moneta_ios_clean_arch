//
//  FakeCurrencyRateRepository.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//
import os
@testable import CurrencyRateApp

actor FakeCurrencyRateRepository: CurrencyRateRepository {
    var currenciesResult: Result<[Currency], Error>
    var ratesResult: Result<[ExchangeRate], Error>
    var concurrencyBarrier: AsyncBarrier?
    
    private(set) var getCurrenciesCallCount = 0
    private(set) var getExchangeRatesCallCount = 0
    
    init(
        currencies: [Currency] = [],
        rates: [ExchangeRate] = [],
        concurrencyBarrier: AsyncBarrier? = nil
    ) {
        self.currenciesResult = .success(currencies)
        self.ratesResult = .success(rates)
        self.concurrencyBarrier = concurrencyBarrier
    }
    
    func setCurrenciesResult(_ result: Result<[Currency], Error>) {
            currenciesResult = result
    }

    func setRatesResult(_ result: Result<[ExchangeRate], Error>) {
        ratesResult = result
    }

    func getCurrencies() async throws -> [Currency] {
        getCurrenciesCallCount += 1
        if let barrier = concurrencyBarrier {
                await barrier.arriveAndWait()
        }
        return try currenciesResult.get()
    }

    func getExchangeRates() async throws -> [ExchangeRate] {
        getExchangeRatesCallCount += 1
        if let barrier = concurrencyBarrier {
                await barrier.arriveAndWait()
        }
        return try ratesResult.get()
    }
}
