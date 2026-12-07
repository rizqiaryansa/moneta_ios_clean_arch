//
//  CurrencyCatalogueRecord.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation
import SwiftData

// SwiftData @Model Entities (Must stay strictly inside @ModelActor!)
// Mirrors Android's Room `currency_country` table

@Model
final class CurrencyCatalogueRecord {
    @Attribute(.unique) var cacheKey: Int
    var updatedAt: Date
    var payload: Data
    
    init(cacheKey: Int = 1, updatedAt: Date, payload: Data) {
        self.cacheKey = cacheKey
        self.updatedAt = updatedAt
        self.payload = payload
    }
}
