//
//  CurrencyViewModelsTests.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Foundation
import Testing
@testable import CurrencyRateApp

@Suite("ViewModels Parity")
@MainActor
struct CurrencyViewModelsTests {

    // CurrencyRateViewModel

    @Test("Starts with default USD, amount 1, idle status, and closed sheet")
    func startsWithExpectedDefaults() {
        let repo = FakeCurrencyRateRepository()
        let viewModel = CurrencyRateViewModel(
            getCurrenciesRateUseCase: GetCurrenciesRateUseCase(repository: repo)
        )

        #expect(viewModel.selectedCurrencyCode == "USD")
        #expect(viewModel.amountInput == "1")
        #expect(viewModel.rateStatus == .idle)
        #expect(viewModel.isCurrencySheetPresented == false)
    }

    @Test("Falls back to 1.0 when amount input is empty or invalid")
    func invalidAmountFallsBackToOne() async {
        let repo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "USD", name: "United States"),
                Currency(code: "EUR", name: "Euro")
            ],
            rates: [
                ExchangeRate(targetCurrencyCode: "USD", rate: 1.0),
                ExchangeRate(targetCurrencyCode: "EUR", rate: 0.92)
            ]
        )
        let viewModel = CurrencyRateViewModel(
            getCurrenciesRateUseCase: GetCurrenciesRateUseCase(repository: repo)
        )

        viewModel.updateAmount("not-a-number")
        viewModel.loadRates()
        await viewModel.loadRatesTask?.value

        guard case .success(let items) = viewModel.rateStatus else {
            Issue.record("Expected .success status, got \(viewModel.rateStatus)")
            return
        }

        let eur = items.first { $0.currencyCode == "EUR" }
        #expect(eur?.rate == "0.92")
    }

    @Test("Selecting a currency closes sheet and recalculates rates")
    func selectingCurrencyDismissesSheetAndReloads() async {
        let repo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "USD", name: "United States"),
                Currency(code: "EUR", name: "Euro")
            ],
            rates: [
                ExchangeRate(targetCurrencyCode: "USD", rate: 1.0),
                ExchangeRate(targetCurrencyCode: "EUR", rate: 0.5)
            ]
        )
        let viewModel = CurrencyRateViewModel(
            getCurrenciesRateUseCase: GetCurrenciesRateUseCase(repository: repo)
        )

        viewModel.openCurrencySheet()
        #expect(viewModel.isCurrencySheetPresented == true)

        viewModel.updateAmount("10")
        viewModel.selectCurrency("EUR")
        #expect(viewModel.isCurrencySheetPresented == false)
        #expect(viewModel.selectedCurrencyCode == "EUR")

        await viewModel.loadRatesTask?.value

        guard case .success(let items) = viewModel.rateStatus else {
            Issue.record("Expected .success status, got \(viewModel.rateStatus)")
            return
        }
        let usd = items.first { $0.currencyCode == "USD" }
        #expect(usd?.rate == "20.0")
    }

    @Test("Ignores late/stale error from an older request after a newer request succeeds")
    func suppressesStaleErrorAfterNewerRequestSucceeds() async {
        let gatedRepo = GatedCurrencyRateRepository()
        let viewModel = CurrencyRateViewModel(
            getCurrenciesRateUseCase: GetCurrenciesRateUseCase(repository: gatedRepo)
        )

        // Start Request #1 (will pause inside gatedRepo)
        viewModel.loadRates()
        let firstTask = viewModel.loadRatesTask
        await gatedRepo.waitUntilFirstRequestArrives()

        // Start Request #2 (returns immediately with EUR = 10.0)
        viewModel.updateAmount("10")
        viewModel.loadRates()
        await viewModel.loadRatesTask?.value

        // Now release Request #1 with a late failure, must NOT overwrite Request #2's success!
        await gatedRepo.resumeFirstRequest(with: .failure(NetworkError.httpStatus(500)))
        await firstTask?.value

        guard case .success(let items) = viewModel.rateStatus else {
            Issue.record("Stale error overwrote newer success! Got \(viewModel.rateStatus)")
            return
        }
        #expect(items.first?.rate == "10.0")
    }

    // MARK: - CurrencyListViewModel (PICKER-01)

    @Test("Debounces search by 300ms, cancels old query, and reloads full list when cleared")
    func debouncesSearchAndCancelsSupersededQueries() async {
        let repo = FakeCurrencyRateRepository(
            currencies: [
                Currency(code: "USD", name: "United States"),
                Currency(code: "SGD", name: "Singapore Dollar"),
                Currency(code: "EUR", name: "Euro")
            ]
        )
        let sleeper = FakeSleeper(shouldSuspend: true)
        let viewModel = CurrencyListViewModel(
            getCurrenciesListUseCase: GetCurrenciesListUseCase(repository: repo),
            searchCurrenciesUseCase: SearchCurrenciesUseCase(repository: repo),
            sleeper: sleeper
        )

        // Initial load (no debounce) -> sorted alphabetically
        viewModel.loadInitialCurrenciesIfNeeded()
        await viewModel.searchTask?.value

        if case .success(let initial) = viewModel.listStatus {
            #expect(initial.map(\.currencyCode) == ["EUR", "SGD", "USD"])
        } else {
            Issue.record("Expected initial .success status")
        }

        // Type "eu", then quickly replace with "sgd" before debounce finishes
        viewModel.updateSearchQuery("eu")
        viewModel.updateSearchQuery("sgd")

        // Resume the active debounce sleep
        await sleeper.resumeNext()
        await viewModel.searchTask?.value

        let durations = await sleeper.recordedDurations
        #expect(durations.contains(.milliseconds(300)))

        guard case .success(let filtered) = viewModel.listStatus else {
            Issue.record("Expected filtered .success status, got \(viewModel.listStatus)")
            return
        }
        #expect(filtered.map(\.currencyCode) == ["SGD"])

        // Clearing search query reloads the full sorted list
        viewModel.updateSearchQuery("   ")
        await sleeper.resumeNext()
        await viewModel.searchTask?.value

        guard case .success(let reloaded) = viewModel.listStatus else {
            Issue.record("Expected reloaded .success status")
            return
        }
        #expect(reloaded.map(\.currencyCode) == ["EUR", "SGD", "USD"])
    }
}

//Helper Actor for Stale-Request Race Testing
private actor GatedCurrencyRateRepository: CurrencyRateRepository {
    private var currenciesCallIndex = 0
    private var firstRequestContinuation: CheckedContinuation<[Currency], Error>?
    private var arrivalContinuation: CheckedContinuation<Void, Never>?

    func waitUntilFirstRequestArrives() async {
        if currenciesCallIndex >= 1 { return }
        await withCheckedContinuation { continuation in
            arrivalContinuation = continuation
        }
    }

    func resumeFirstRequest(with result: Result<[Currency], Error>) {
        guard let continuation = firstRequestContinuation else { return }
        firstRequestContinuation = nil
        continuation.resume(with: result)
    }

    func getCurrencies() async throws -> [Currency] {
        currenciesCallIndex += 1
        if currenciesCallIndex == 1 {
            arrivalContinuation?.resume()
            arrivalContinuation = nil
            return try await withCheckedThrowingContinuation { continuation in
                firstRequestContinuation = continuation
            }
        }
        return [Currency(code: "USD", name: "United States")]
    }

    func getExchangeRates() async throws -> [ExchangeRate] {
        [ExchangeRate(targetCurrencyCode: "USD", rate: 1.0)]
    }
}
