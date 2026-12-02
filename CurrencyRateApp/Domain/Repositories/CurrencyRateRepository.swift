//
//  CurrencyRateRepository.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

protocol CurrencyRateRepository: Sendable {
    func getCurrencies() async throws -> [Currency]
    func getExchangeRates() async throws -> [ExchangeRate]
}
