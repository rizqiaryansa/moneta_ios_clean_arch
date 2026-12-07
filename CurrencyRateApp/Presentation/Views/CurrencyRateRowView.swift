//
//  CurrencyRateRowView.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 5/12/26.
//

import SwiftUI

struct CurrencyRateRowView: View {
    let item: CurrencyRateUiModel
    
    var body: some View {
        HStack(spacing: 12) {
            CurrencyLetterBadgeView(letter: item.countryLetter)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(item.currencyCode)
                    .font(.body.bold())
                    .foregroundStyle(.white)
                
                Text(item.countryName)
                    .font(.subheadline)
                    .foregroundStyle(.gray)
            }
            
            Spacer(minLength: 8)
            
            Text(item.rate)
                .font(.body.bold())
                .foregroundStyle(.white)
        }
            .padding(.vertical, 8)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("currency_rate_row_\(item.currencyCode)")
        }
    
}
