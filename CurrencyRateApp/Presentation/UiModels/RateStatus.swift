//
//  RateStatus.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

enum RateStatus: Sendable, Equatable {
    case idle
    case loading
    case success([CurrencyRateUiModel])
    case error(String)
}
