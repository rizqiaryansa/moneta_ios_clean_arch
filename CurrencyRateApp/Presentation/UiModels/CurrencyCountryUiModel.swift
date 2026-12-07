//
//  CurrencyCountryUiModel.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

struct CurrencyCountryUiModel: Sendable, Hashable, Identifiable {
    let countryLetter: String
    let currencyCode: String
    let countryName: String
    
    var id: String { currencyCode }
}
