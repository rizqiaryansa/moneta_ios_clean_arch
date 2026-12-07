//
//  CurrencyDataMapper.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

enum CurrencyDataMapper {
    static let cacheTTL: TimeInterval = 30 * 60
    
    static func toDomainCurrencies(from dictionary: [String: String]) -> [Currency] {
        dictionary.map { code, name in
            Currency(code: code.uppercased(), name: name)
        }
    }
    
    static func toDomainExchangeRates(from dictionary: [String: Double]) -> [ExchangeRate] {
        dictionary.map { code, rate in
            ExchangeRate(targetCurrencyCode: code.uppercased(), rate: rate)
        }
    }
    
    static func isFresh(
        updatedAt: Date,
        hasItems: Bool,
        now: Date,
        ttl: TimeInterval = cacheTTL
    ) -> Bool {
        guard hasItems else { return false }
        let elapsed = now.timeIntervalSince(updatedAt)
        return elapsed < ttl
    }
}
