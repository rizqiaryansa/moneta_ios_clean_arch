//
//  ConvertedCurrency.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

import Foundation

struct ConvertedCurrency: Error, Sendable, Equatable, Identifiable {
    let currency: Currency
    let convertedAmount: Double
    
    var id: String { currency.code }
}
