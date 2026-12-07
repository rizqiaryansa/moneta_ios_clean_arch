//
//  CurrencyRateRepositoryImpl.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

import Foundation

struct CurrencyRateRepositoryImpl: CurrencyRateRepository {
    
    private let currenciesCache: SingleFlightCache<Currency>
    private let ratesCache: SingleFlightCache<ExchangeRate>
    
    init(
        remoteDataSource: any CurrencyRateRemoteDataSource,
        localDataSource: any CurrencyLocalDataSource,
        clock: any WallClock = SystemWallClock(),
        ttl: TimeInterval = CurrencyDataMapper.cacheTTL
    ) {
        self.currenciesCache = SingleFlightCache(
            clock: clock,
            ttl: ttl,
            readLocal: {
                guard let snapshot = try await localDataSource.getCurrenciesSnapshot() else {
                    return nil
                }
                return CachedPayload(updatedAt: snapshot.updatedAt,
                                     items: snapshot.currencies)
            },
            fetchRemote: {
                let rawMap = try await remoteDataSource.getCurrencyList()
                return CurrencyDataMapper.toDomainCurrencies(from: rawMap)
            },
            saveLocal: { payload in
                let snapshot = CurrencyCatalogueSnapshot(
                    updatedAt: payload.updatedAt,
                    currencies: payload.items
                )
                try await localDataSource.saveCurrenciesSnapshot(snapshot)
            }
        )
        
        self.ratesCache = SingleFlightCache(
            clock: clock,
            ttl: ttl,
            readLocal: {
                guard let snapshot = try await
                        localDataSource.getExchangeRatesSnapshot() else {
                    return nil
                }
                return CachedPayload(updatedAt: snapshot.updatedAt,
                                     items: snapshot.rates)
            },
            fetchRemote: {
                let rawMap = try await remoteDataSource.getCurrencyRateList()
                return CurrencyDataMapper.toDomainExchangeRates(from: rawMap)
            },
            saveLocal: { payload in
                let snapshot = ExchangeRatesSnapshot(
                    updatedAt: payload.updatedAt,
                    rates: payload.items
                )
                try await localDataSource.saveExchangeRatesSnapshot(snapshot)
            }
        )
    }
    
    func getCurrencies() async throws -> [Currency] {
        try await currenciesCache.load()
    }
    
    func getExchangeRates() async throws -> [ExchangeRate] {
        try await ratesCache.load()
    }
}
