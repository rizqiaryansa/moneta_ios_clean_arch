//
//  DomainUseCasesTests.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Testing

@testable import CurrencyRateApp

@Suite("Domain UseCases Parity")
struct DomainUseCasesTests {

    @Test(
        "Convers non-USD base amount, trims/uppercase code, and sorts by currency name"
    )
    func convertsNonUSDBaseAndSortsByName() async throws {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "JPY", name: "Japanese Yen"),
                Currency(code: "EUR", name: "Euro"),
                Currency(code: "USD", name: "US Dollar"),
            ],
            rates: [
                ExchangeRate(targetCurrencyCode: "USD", rate: 1.0),
                ExchangeRate(targetCurrencyCode: "EUR", rate: 0.8),
                ExchangeRate(targetCurrencyCode: "JPY", rate: 150.0),
            ]
        )

        let useCase = GetCurrenciesRateUseCase(repository: fakeRepo)

        let result = try await useCase(
            amount: 10.0,
            selectedBaseCurrency: "eur "
        )

        #expect(result.map(\.currency.code) == ["EUR", "JPY", "USD"])
        #expect(abs(result[0].convertedAmount - 10.0) < 0.001)
        #expect(abs(result[1].convertedAmount - 1875.0) < 0.001)
        #expect(abs(result[2].convertedAmount - 12.5) < 0.001)
    }

    @Test("Skips currencies that do not have a matching target exchange rate")
    func skipsCurrenciesMissingTargetRate() async throws {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "USD", name: "US Dollar"),
                Currency(code: "XXX", name: "Missing Rate Currency"),
                Currency(code: "EUR", name: "Euro"),
            ],
            rates: [
                ExchangeRate(targetCurrencyCode: "USD", rate: 1.0),
                ExchangeRate(targetCurrencyCode: "EUR", rate: 0.92),
            ]
        )
        let useCase = GetCurrenciesRateUseCase(repository: fakeRepo)

        let result = try await useCase(
            amount: 100.0,
            selectedBaseCurrency: "USD"
        )

        #expect(result.map(\.currency.code) == ["EUR", "USD"])
        #expect(abs(result[0].convertedAmount - 92.0) < 0.001)
        #expect(abs(result[1].convertedAmount - 100.0) < 0.001)
    }

    @Test("Returns empty list when exchange rates list is empty")
    func returnsEmptyListWhenRatesAreEmpty() async throws {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [Currency(code: "USD", name: "US Dollar")],
            rates: []
        )
        let useCase = GetCurrenciesRateUseCase(repository: fakeRepo)

        let result = try await useCase(
            amount: 10.0,
            selectedBaseCurrency: "USD"
        )

        #expect(result.isEmpty)
    }

    @Test("Throws unsupportedCurrency when selected base currency is missing")
    func throwsForUnsupportedBaseCurrency() async {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [Currency(code: "USD", name: "US Dollar")],
            rates: [ExchangeRate(targetCurrencyCode: "USD", rate: 1.0)]
        )
        let useCase = GetCurrenciesRateUseCase(repository: fakeRepo)

        await #expect(
            throws: CurrencyConversionError.unsupportedCurrency(code: "XYZ")
        ) {
            try await useCase(amount: 10.0, selectedBaseCurrency: "xyz")
        }
    }

    @Test(
        "Throws invalidRate when selected base currency rate is zero or negative"
    )
    func throwsForZeroOrNegativeRate() async {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [Currency(code: "USD", name: "US Dollar")],
            rates: [ExchangeRate(targetCurrencyCode: "USD", rate: 0.0)]
        )
        let useCase = GetCurrenciesRateUseCase(repository: fakeRepo)

        await #expect(
            throws: CurrencyConversionError.invalidRate(code: "USD", rate: 0.0)
        ) {
            try await useCase(amount: 10.0, selectedBaseCurrency: "USD")
        }
    }

    @Test(
        "Starts getCurrencies and getExchangeRates concurrently via async let"
    )
    func fetchesCurrenciesAndRatesConcurrently() async throws {
        // Barrier requires BOTH calls to arrive before EITHER can finish.
        let barrier = AsyncBarrier(expectedCount: 2)
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [Currency(code: "USD", name: "US Dollar")],
            rates: [ExchangeRate(targetCurrencyCode: "USD", rate: 1.0)],
            concurrencyBarrier: barrier
        )
        let useCase = GetCurrenciesRateUseCase(repository: fakeRepo)

        let result = try await useCase(amount: 5.0, selectedBaseCurrency: "USD")

        #expect(result.count == 1)
        #expect(result[0].convertedAmount == 5.0)
        #expect(await fakeRepo.getCurrenciesCallCount == 1)
        #expect(await fakeRepo.getExchangeRatesCallCount == 1)
    }

    //GetCurrenciesListUseCase

    @Test("Returns currencies sorted alphabetically by name")
    func returnsCurrenciesSortedByName() async throws {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "USD", name: "US Dollar"),
                Currency(code: "AUD", name: "Australian Dollar"),
                Currency(code: "EUR", name: "Euro"),
            ]
        )
        let useCase = GetCurrenciesListUseCase(repository: fakeRepo)

        let result = try await useCase()

        #expect(
            result.map(\.name) == ["Australian Dollar", "Euro", "US Dollar"]
        )
    }

    //SearchCurrenciesUseCase

    @Test(
        "Filters by code or name case-insensitively and returns all for empty keyword"
    )
    func searchesCurrenciesCaseInsensitively() async throws {
        let fakeRepo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "JPY", name: "Japanese Yen"),
                Currency(code: "USD", name: "US Dollar"),
                Currency(code: "EUR", name: "Euro"),
            ]
        )
        let useCase = SearchCurrenciesUseCase(repository: fakeRepo)

        let byCode = try await useCase(keyword: "jp")
        #expect(byCode.map(\.code) == ["JPY"])

        let byName = try await useCase(keyword: "dollar")
        #expect(byName.map(\.code) == ["USD"])

        let emptyKeyword = try await useCase(keyword: "")
        #expect(emptyKeyword.count == 3)

        let noMatch = try await useCase(keyword: "XYZ")
        #expect(noMatch.isEmpty)
    }
}
