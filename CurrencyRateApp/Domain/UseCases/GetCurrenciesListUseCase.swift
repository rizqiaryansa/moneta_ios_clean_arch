//
//  GetCurrenciesListUseCase.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

struct GetCurrenciesListUseCase: Sendable {
    private let repository: any CurrencyRateRepository
    
    init(repository: any CurrencyRateRepository) {
        self.repository = repository
    }
    
    func callAsFunction() async throws -> [Currency] {
        try await repository
            .getCurrencies()
            .sorted { (first, second) in first.name < second.name }
    }
}
