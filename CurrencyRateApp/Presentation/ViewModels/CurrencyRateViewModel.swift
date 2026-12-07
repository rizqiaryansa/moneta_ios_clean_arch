//
//  CurrencyRateViewModel.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

import Observation
import Foundation

@MainActor
@Observable
final class CurrencyRateViewModel {
    
    static let defaultCurrencyCode = "USD"
    static let defaultAmountInput = "1"
    
    var selectedCurrencyCode: String
    var amountInput: String
    var isCurrencySheetPresented: Bool = false
    private(set) var rateStatus: RateStatus = .idle
    
    @ObservationIgnored private let getCurrenciesRateUseCase: GetCurrenciesRateUseCase
    @ObservationIgnored private(set) var loadRatesTask: Task<Void, Never>?
    @ObservationIgnored private var activeRequestToken = UUID()
    
    init(
        getCurrenciesRateUseCase: GetCurrenciesRateUseCase,
        initialCurrencyCode: String = CurrencyRateViewModel.defaultCurrencyCode,
        initialAmountInput: String = CurrencyRateViewModel.defaultAmountInput,
         activeRequestToken: UUID = UUID()) {
        self.selectedCurrencyCode = initialCurrencyCode
        self.amountInput = initialAmountInput
        self.getCurrenciesRateUseCase = getCurrenciesRateUseCase
    }
    
    func loadInitialRatesIfNeeded() {
        guard case .idle = rateStatus else { return }
        loadRates()
    }
    
    func updateAmount(_ newAmount: String) {
        amountInput = newAmount
    }
    
    func openCurrencySheet() {
        isCurrencySheetPresented = true
    }
    
    func dismissCurrencySheet() {
        isCurrencySheetPresented = false
    }
    
    func selectCurrency(_ currencyCode: String) {
        selectedCurrencyCode = currencyCode
        isCurrencySheetPresented = false
        loadRates()
    }
    
    func fetchRatestTapped() {
        loadRates()
    }
    
    func cancelPendingTasks() {
        loadRatesTask?.cancel()
        loadRatesTask = nil
    }
    
    func loadRates() {
        loadRatesTask?.cancel()
        let requestToken = UUID()
        activeRequestToken = requestToken
        
        let currency = selectedCurrencyCode
        let trimmedAmount = amountInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let parsedAmount = Double(trimmedAmount) ?? 1.0
        
        rateStatus = .loading
        
        loadRatesTask = Task { [weak self, getCurrenciesRateUseCase] in
            do {
                let converted = try await getCurrenciesRateUseCase(
                    amount: parsedAmount,
                    selectedBaseCurrency: currency
                )
                guard let self, !Task.isCancelled, self.activeRequestToken == requestToken else {
                    return
                }
                self.rateStatus = .success(CurrencyUiMapper.toRateUiModels(converted))
            } catch {
                // Guard error path too: late errors must never overwrite newer UI state!
                guard let self, !Task.isCancelled, self.activeRequestToken == requestToken else {
                    return
                }
                if error is CancellationError || (error as? URLError)?.code == .cancelled {
                    return
                }
                
                let msg = error.localizedDescription.isEmpty ? "Failed to load exchange rates" : error.localizedDescription
                self.rateStatus = .error(msg)
            }
        }
    }
}
