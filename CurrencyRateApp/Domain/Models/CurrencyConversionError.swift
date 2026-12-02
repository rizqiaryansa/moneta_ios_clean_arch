//
//  CurrencyConversionError.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

import Foundation

//Typed domain errors (replaces Kotlin's `IllegalArgumentException` + adds zero/NaN guard).
enum CurrencyConversionError: Error, Sendable, Equatable, LocalizedError {
    
    case unsupportedCurrency(code: String)
    case invalidRate(code: String, rate: Double)
    
    var errorDescription: String? {
        switch self {
        case .unsupportedCurrency(let code):
            return "Unsupported currency: \(code)"
        case .invalidRate(let code, _):
            return "Invalid exchange rate for currency: \(code)"
        }
    }
}
