//
//  CurrencyListViewModel.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

import Observation
import Foundation

@MainActor
@Observable
final class CurrencyListViewModel {
    static let defaultDebounceDuration: Duration = .milliseconds(300)
    
    var searchQuery: String = ""
    private(set) var listStatus: CurrencyListStatus = .idle
    
    @ObservationIgnored private let getCurrenciesListUseCase: GetCurrenciesListUseCase
    @ObservationIgnored private let searchCurrenciesUseCase: SearchCurrenciesUseCase
    @ObservationIgnored private let sleeper: any Sleeper
    @ObservationIgnored private let debounceDuration: Duration
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?
    @ObservationIgnored private var activeSearchToken = UUID()
    
    init(
        getCurrenciesListUseCase: GetCurrenciesListUseCase,
        searchCurrenciesUseCase: SearchCurrenciesUseCase,
        sleeper: any Sleeper = SystemSleeper(),
        debounceDuration: Duration = CurrencyListViewModel.defaultDebounceDuration
    ) {
        self.getCurrenciesListUseCase = getCurrenciesListUseCase
        self.searchCurrenciesUseCase = searchCurrenciesUseCase
        self.sleeper = sleeper
        self.debounceDuration = debounceDuration
    }
    
    func loadInitialCurrenciesIfNeeded() {
        guard case .idle = listStatus else { return }
        runSearchQuery(searchQuery, shouldDebounce: false)
    }
    
    func updateSearchQuery(_ newQuery: String) {
        guard newQuery != searchQuery else { return }
        searchQuery = newQuery
        runSearchQuery(newQuery, shouldDebounce: true)
    }
    
    func cancelPendingTasks() {
        searchTask?.cancel()
        searchTask = nil
    }
    
    private func runSearchQuery(_ query: String, shouldDebounce: Bool) {
        searchTask?.cancel()
        let searchToken = UUID()
        activeSearchToken = searchToken
        
        searchTask = Task { [weak self, getCurrenciesListUseCase, searchCurrenciesUseCase, sleeper, debounceDuration] in
            do {
                if shouldDebounce {
                    try await sleeper.sleep(for: debounceDuration)
                }
                
                guard let self, !Task.isCancelled, self.activeSearchToken == searchToken else {
                    return
                }
                
                self.listStatus = .loading
                
                let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
                
                let currencies: [Currency]
                if trimmed.isEmpty {
                    currencies = try await getCurrenciesListUseCase()
                } else {
                    currencies = try await searchCurrenciesUseCase(keyword: query)
                }
                
                self.listStatus = .success(
                    CurrencyUiMapper.toCountryUiModels(currencies)
                )
            } catch {
                guard let self, !Task.isCancelled, self.activeSearchToken == searchToken else {
                    return
                }
                
                if error is CancellationError || (error as? URLError)?.code == .cancelled {
                    return
                }
                
                let msg = error.localizedDescription.isEmpty ? "Failed to find currencies" : error.localizedDescription
                
                self.listStatus = .error(msg)
            }
        }
    }
}
