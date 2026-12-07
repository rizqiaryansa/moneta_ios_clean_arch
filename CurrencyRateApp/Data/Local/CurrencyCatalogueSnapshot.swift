//
//  CurrencyCatalogueSnapshot.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

// Sendable Value Snapshots (Safe to cross actor boundaries)
struct CurrencyCatalogueSnapshot: Sendable, Equatable {
    let updatedAt: Date
    let currencies: [Currency]
}
