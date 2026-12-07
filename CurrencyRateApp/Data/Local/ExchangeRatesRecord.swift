//
//  ExchangeRatesRecord.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import SwiftData
import Foundation

// Mirrors Android's Room `currency_rates` table
@Model
final class ExchangeRatesRecord {
    @Attribute(.unique) var cacheKey: Int
    var updatedAt: Date
    var payload: Data
    
    init(cacheKey: Int = 1, updatedAt: Date, payload: Data) {
        self.cacheKey = cacheKey
        self.updatedAt = updatedAt
        self.payload = payload
    }
}
