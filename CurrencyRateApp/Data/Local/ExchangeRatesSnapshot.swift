//
//  ExchangeRatesSnapshot.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

struct ExchangeRatesSnapshot: Sendable, Equatable {
    let updatedAt: Date
    let rates: [ExchangeRate]
}
