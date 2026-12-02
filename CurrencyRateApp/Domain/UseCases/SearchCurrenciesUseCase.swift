//
//  SearchCurrenciesUseCase.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

import Foundation

struct SearchCurrenciesUseCase: Sendable {
    private let repository: any CurrencyRateRepository
    
    init(repository: any CurrencyRateRepository) {
        self.repository = repository
    }
    
    func callAsFunction(keyword: String) async throws -> [Currency] {
        let currencies = try await repository.getCurrencies()
        
        // Kotlin's `contains("")` returns `true`, whereas Swift`s
        // `localizedCaseInsensitiveContains("")` returns `false`.
        guard !keyword.isEmpty else {
            return currencies
        }
        
        return currencies.filter { currency in
            currency.code.localizedCaseInsensitiveContains(keyword) ||
            currency.name.localizedCaseInsensitiveContains(keyword)
        }
    }
}
