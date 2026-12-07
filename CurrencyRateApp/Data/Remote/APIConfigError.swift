//
//  ApiConfigError.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

enum APIConfigError: Error, Sendable, Equatable, LocalizedError {
    case missingOrInvalidValue(key: String)
    
    var errorDescription: String? {
        switch self {
        case .missingOrInvalidValue(let key):
            return "Missing or invalid info.plist configuration for key: \(key)"
        }
    }
}
