//
//  CurrencyLocalDataSource.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import SwiftData
import Foundation

// Returns immutable `Sendable` snapshots - never exposes SwiftData `@Model` objects.

protocol CurrencyLocalDataSource: Sendable {
    func getCurrenciesSnapshot() async throws -> CurrencyCatalogueSnapshot?
    func saveCurrenciesSnapshot(_ snapshot: CurrencyCatalogueSnapshot) async throws
    func getExchangeRatesSnapshot() async throws -> ExchangeRatesSnapshot?
    func saveExchangeRatesSnapshot(_ snapshot: ExchangeRatesSnapshot) async throws
}

// Background isolated SwiftData store using `@ModelActor`.
// Replaces Room `CurrencyRateDatabase` + `CurrencyRateDao` + CurrencyRateConverters`.
@ModelActor
actor SwiftDataCurrencyLocalDataSource: CurrencyLocalDataSource {
    
    private static let singletonCacheKey = 1
    
    private struct StoredCurrencyDTO: Codable {
        let code: String
        let name: String
    }
    
    private struct StoredExchangeRateDTO: Codable {
        let targetCurrencyCode: String
        let rate: Double
    }
    
    func getCurrenciesSnapshot() async throws -> CurrencyCatalogueSnapshot? {
        
        let key = Self.singletonCacheKey
        let descriptor = FetchDescriptor<CurrencyCatalogueRecord>(
            predicate: #Predicate { $0.cacheKey == key }
        )
        
        guard let record = try modelContext.fetch(descriptor).first else {
            return nil
        }
        
        let stored = try JSONDecoder().decode([StoredCurrencyDTO].self, from: record.payload)
        
        let currencies = stored.map { Currency(code: $0.code, name: $0.name)
        }
        
        return CurrencyCatalogueSnapshot(
            updatedAt: record.updatedAt, currencies: currencies
        )
    }
    
    func saveCurrenciesSnapshot(_ snapshot: CurrencyCatalogueSnapshot) async throws {
        let stored = snapshot.currencies.map {
            StoredCurrencyDTO(code: $0.code, name: $0.name)
        }
        
        let encodedPayload = try JSONEncoder().encode(stored)
        
        let key = Self.singletonCacheKey
        let descriptor = FetchDescriptor<CurrencyCatalogueRecord>(
            predicate: #Predicate { $0.cacheKey == key }
        )
        
        if let existing = try
            modelContext.fetch(descriptor).first {
            existing.updatedAt = snapshot.updatedAt
            existing.payload = encodedPayload
        } else {
            let record = CurrencyCatalogueRecord(
                cacheKey: key,
                updatedAt: snapshot.updatedAt,
                payload: encodedPayload
            )
            modelContext.insert(record)
        }
        
        // Atomic commit: updatedAt + payload persisted together
        try modelContext.save()
    }
    
    func getExchangeRatesSnapshot() async throws -> ExchangeRatesSnapshot? {
        let key = Self.singletonCacheKey
        
        let descriptor = FetchDescriptor<ExchangeRatesRecord>(
            predicate: #Predicate { $0.cacheKey == key }
        )
        
        guard let record = try
                modelContext.fetch(descriptor).first else {
            return nil
        }
        
        let stored = try
        JSONDecoder().decode([StoredExchangeRateDTO].self, from: record.payload)
        
        let rates = stored.map {
            ExchangeRate(targetCurrencyCode: $0.targetCurrencyCode, rate: $0.rate)
        }
        
        return ExchangeRatesSnapshot(updatedAt: record.updatedAt, rates: rates)
    }
    
    func saveExchangeRatesSnapshot(_ snapshot: ExchangeRatesSnapshot) async throws {
        let stored = snapshot.rates.map {
            StoredExchangeRateDTO(targetCurrencyCode: $0.targetCurrencyCode, rate: $0.rate)
        }
        
        let encodedPayload = try JSONEncoder().encode(stored)
        
        let key = Self.singletonCacheKey
        let descriptor = FetchDescriptor<ExchangeRatesRecord>(
            predicate: #Predicate { $0.cacheKey == key }
        )
        
        if let existing = try
            modelContext.fetch(descriptor).first {
            existing.updatedAt = snapshot.updatedAt
            existing.payload = encodedPayload
        } else {
            let record = ExchangeRatesRecord(
                cacheKey: key,
                updatedAt: snapshot.updatedAt,
                payload: encodedPayload
            )
            modelContext.insert(record)
        }
        
        try modelContext.save()
    }
}
