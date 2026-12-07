//
//  AppContainer.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import Foundation

// Wires all dependencies explicitly through initializers
@MainActor
final class AppContainer {
    let currencyRateViewModel: CurrencyRateViewModel
    
    private let getCurrenciesListUseCase: GetCurrenciesListUseCase
    private let searchCurrenciesUseCase: SearchCurrenciesUseCase
    private let sleeper: any Sleeper
    
    init(
        repository: any CurrencyRateRepository,
        sleeper: any Sleeper = SystemSleeper()
    ) {
        let getRateUseCase = GetCurrenciesRateUseCase(repository: repository)
        self.getCurrenciesListUseCase = GetCurrenciesListUseCase(repository: repository)
        self.searchCurrenciesUseCase = SearchCurrenciesUseCase(repository: repository)
        self.sleeper = sleeper
        
        self.currencyRateViewModel = CurrencyRateViewModel(
            getCurrenciesRateUseCase: getRateUseCase
        )
    }
    
    // Creates a fresh ViewModel every time the currency picker sheet opens.
    func makeCurrencyListViewModel() -> CurrencyListViewModel {
        CurrencyListViewModel(
            getCurrenciesListUseCase: getCurrenciesListUseCase, searchCurrenciesUseCase: searchCurrenciesUseCase,
            sleeper: sleeper
        )
    }
    
    static func makeDefault() -> AppContainer {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("--uitesting") {
            let shouldFail = args.contains("--uitesting-error")
            return AppContainer(repository: UITestingFixtureRepository(shouldFail: shouldFail)
            )
        }
        #endif
        
        return makeLive()
    }
    
    private static func makeLive() -> AppContainer {
        let remoteDataSource: any CurrencyRateRemoteDataSource
        do {
            let apiConfig = try APIConfig.fromBundle()
            remoteDataSource = URLSessionCurrencyRateRemoteDataSource(config: apiConfig)
        } catch {
            remoteDataSource = FailingRemoteDataSource(error: error)
        }
        
        let localDataSource: any CurrencyLocalDataSource
        do {
            let container = try CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: false)
            localDataSource = SwiftDataCurrencyLocalDataSource(modelContainer: container)
        } catch {
            let fallbackContainer = try! CurrencyModelContainerFactory.makeContainer(isStoredInMemoryOnly: true)
            localDataSource = SwiftDataCurrencyLocalDataSource(modelContainer: fallbackContainer)
        }
        
        let repository = CurrencyRateRepositoryImpl(
            remoteDataSource: remoteDataSource,
            localDataSource: localDataSource,
            clock: SystemWallClock()
        )
        
        return AppContainer(repository: repository)
    }
}

private struct FailingRemoteDataSource: CurrencyRateRemoteDataSource {
    let error: any Error
    
    func getCurrencyList() async throws -> [String : String] {
        throw error
    }
    
    func getCurrencyRateList() async throws -> [String : Double] {
        throw error
    }
}

#if DEBUG
// 100% offline deterministic fixture repository used ONLY when launched with `--uitesting`.
// Matches Acceptance ID `UI-01` (includes USD "United States" = 1.0 and SGD "Singapore Dollar").
private struct UITestingFixtureRepository: CurrencyRateRepository {
    let shouldFail: Bool

    func getCurrencies() async throws -> [Currency] {
        if shouldFail {
            throw NetworkError.httpStatus(503)
        }
        return Self.fixtureCurrencies
    }

    func getExchangeRates() async throws -> [ExchangeRate] {
        if shouldFail {
            throw NetworkError.httpStatus(503)
        }
        return Self.fixtureRates
    }

    private static let fixtureCurrencies: [Currency] = [
        Currency(code: "AFN", name: "Afghan Afghani"),
        Currency(code: "AUD", name: "Australian Dollar"),
        Currency(code: "BRL", name: "Brazilian Real"),
        Currency(code: "GBP", name: "British Pound Sterling"),
        Currency(code: "CAD", name: "Canadian Dollar"),
        Currency(code: "CNY", name: "Chinese Yuan"),
        Currency(code: "DKK", name: "Danish Krone"),
        Currency(code: "EUR", name: "Euro"),
        Currency(code: "HKD", name: "Hong Kong Dollar"),
        Currency(code: "INR", name: "Indian Rupee"),
        Currency(code: "IDR", name: "Indonesian Rupiah"),
        Currency(code: "JPY", name: "Japanese Yen"),
        Currency(code: "MYR", name: "Malaysian Ringgit"),
        Currency(code: "MXN", name: "Mexican Peso"),
        Currency(code: "NZD", name: "New Zealand Dollar"),
        Currency(code: "NOK", name: "Norwegian Krone"),
        Currency(code: "PHP", name: "Philippine Peso"),
        Currency(code: "SGD", name: "Singapore Dollar"),
        Currency(code: "KRW", name: "South Korean Won"),
        Currency(code: "SEK", name: "Swedish Krona"),
        Currency(code: "CHF", name: "Swiss Franc"),
        Currency(code: "THB", name: "Thai Baht"),
        Currency(code: "USD", name: "United States")
    ]

    private static let fixtureRates: [ExchangeRate] = [
        ExchangeRate(targetCurrencyCode: "AFN", rate: 62.75),
        ExchangeRate(targetCurrencyCode: "AUD", rate: 1.4123),
        ExchangeRate(targetCurrencyCode: "BRL", rate: 5.1858),
        ExchangeRate(targetCurrencyCode: "GBP", rate: 0.78),
        ExchangeRate(targetCurrencyCode: "CAD", rate: 1.3669),
        ExchangeRate(targetCurrencyCode: "CNY", rate: 6.9088),
        ExchangeRate(targetCurrencyCode: "DKK", rate: 6.3192),
        ExchangeRate(targetCurrencyCode: "EUR", rate: 0.92),
        ExchangeRate(targetCurrencyCode: "HKD", rate: 7.8169),
        ExchangeRate(targetCurrencyCode: "INR", rate: 90.7737),
        ExchangeRate(targetCurrencyCode: "IDR", rate: 16802.27),
        ExchangeRate(targetCurrencyCode: "JPY", rate: 154.48),
        ExchangeRate(targetCurrencyCode: "MYR", rate: 3.886),
        ExchangeRate(targetCurrencyCode: "MXN", rate: 17.1469),
        ExchangeRate(targetCurrencyCode: "NZD", rate: 1.6715),
        ExchangeRate(targetCurrencyCode: "NOK", rate: 9.5276),
        ExchangeRate(targetCurrencyCode: "PHP", rate: 57.543),
        ExchangeRate(targetCurrencyCode: "SGD", rate: 1.26438),
        ExchangeRate(targetCurrencyCode: "KRW", rate: 1440.63),
        ExchangeRate(targetCurrencyCode: "SEK", rate: 9.0281),
        ExchangeRate(targetCurrencyCode: "CHF", rate: 0.7722),
        ExchangeRate(targetCurrencyCode: "THB", rate: 31.004),
        ExchangeRate(targetCurrencyCode: "USD", rate: 1.0)
    ]
}
#endif
