//
//  GetCurrenciesRateUseCase.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

import Foundation

// Value tpe (`struct`) + `: Sendable` -> zero mutable state, safe from any actor.

struct GetCurrenciesRateUseCase: Sendable {
    private let repository: any CurrencyRateRepository
    
    init (repository: any CurrencyRateRepository) {
        self.repository = repository
    }
    
    // `callAsFunction` mirrors Kotlin's `suspend operator fun invoke(..)`.
    func callAsFunction(
        amount: Double,
        selectedBaseCurrency: String
    ) async throws -> [ConvertedCurrency] {
        let selectedCode = selectedBaseCurrency
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        
        // Structured concurrency: start both fetches in parallel (like Kotlin `async { }`).
        // If either throws or parent cancels, Swift automatically cancels the other child task.
        async let currenciesTask = repository.getCurrencies()
        async let exchangeRatesTask = repository.getExchangeRates()
        
        let (currencies, exchangeRates) = try await (currenciesTask, exchangeRatesTask)
        
        guard !exchangeRates.isEmpty else {
            return []
        }
        
        // `uniquingKeysWith` safely mirroes Kotlin's `assosicateBy` without crashing on duplicates.
        let ratesByTargetCode = Dictionary(
            exchangeRates.map{
                ($0.targetCurrencyCode, $0.rate)
            },
            uniquingKeysWith: { _, newValue in newValue }
        )
        
        guard let selectedRate = ratesByTargetCode[selectedCode] else {
            throw CurrencyConversionError.unsupportedCurrency(code: selectedCode)
        }
        
        // guard: prevent division by zero / NaN / infinity
        guard selectedRate.isFinite, selectedRate > 0 else {
            throw CurrencyConversionError.invalidRate(code: selectedCode, rate: selectedRate)
        }
        
        let amountInApiBaseCurrency = amount / selectedRate
        
        // `compactMap` mirrors Kotlin's `mapNotNull` (skips currencies missing a target rate).
        return currencies
            .compactMap { currency -> ConvertedCurrency? in
                guard let targetRate = ratesByTargetCode[currency.code] else {
                        return nil
                }
                return ConvertedCurrency(currency: currency,
                                         convertedAmount: amountInApiBaseCurrency * targetRate
                )
            }.sorted { first, second in
                first.currency.name < second.currency.name
            }
    }
}
