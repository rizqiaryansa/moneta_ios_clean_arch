//
//  ExchangeRate.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

struct ExchangeRate: Sendable, Hashable {
    let targetCurrencyCode: String
    let rate: Double
}
