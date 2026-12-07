//
//  CurrencyListStatus.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

enum CurrencyListStatus: Sendable, Equatable {
    case idle
    case loading
    case success([CurrencyCountryUiModel])
    case error(String)
}
