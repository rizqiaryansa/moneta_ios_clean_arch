//
//  NetworkError.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

enum NetworkError: Error, Sendable, Equatable, LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case decodingFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Failed to construct a valid request URL."
        case .invalidResponse:
            return "Received an invalid response from the server."
        case .httpStatus(let code):
            return "Server returned HTTP status \(code)."
        case .decodingFailed:
            return "Failed to decode server response."
        }
    }
}
