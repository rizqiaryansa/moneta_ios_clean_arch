//
//  CurrencyRateUiModel.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

struct CurrencyRateUiModel: Sendable, Hashable, Identifiable {
    let countryLetter: String
    let currencyCode: String
    let countryName: String
    let rate: String
    
    var id: String { currencyCode }
}
