//
//  CurrencyUiMapper.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

enum CurrencyUiMapper {
    
    static func toRateUiModels(_ items: [ConvertedCurrency]) -> [CurrencyRateUiModel] {
        items.map { item in
            CurrencyRateUiModel(
                countryLetter: currencyLetter(from: item.currency.name),
                currencyCode: item.currency.code,
                countryName: item.currency.name,
                rate: String(item.convertedAmount)
            )
        }
    }
    
    static func toCountryUiModels(_ currencies: [Currency]) -> [CurrencyCountryUiModel] {
        currencies.map { currency in
            CurrencyCountryUiModel(
                countryLetter: currencyLetter(from: currency.name),
                currencyCode: currency.code,
                countryName: currency.name
            )
        }
    }
    
    static func currencyLetter(from name: String) -> String {
        guard let firstChar = name.first else { return "" }
        return String(firstChar).uppercased()
    }
}
