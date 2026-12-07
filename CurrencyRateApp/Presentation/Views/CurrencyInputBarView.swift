//
//  CurrencyInputBar.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

import SwiftUI

struct CurrencyInputBarView: View {
    
    @Binding var amount: String
    let selectedCurrency: String
    let onCurrencySelectorTrap: () -> Void
    
    var body: some View {
        HStack(spacing: 8) {
            TextField("Amount", text: $amount)
                .keyboardType(.decimalPad)
                .foregroundStyle(.white)
                .tint(.white)
                .accessibilityIdentifier("currency_amount")
            
            Button(action: onCurrencySelectorTrap) {
                HStack(spacing: 6) {
                    Text(selectedCurrency)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.white)
                    
                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
            .accessibilityLabel("Select currency, current \(selectedCurrency)")
            .accessibilityIdentifier("currency_selector_button")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.6), lineWidth: 1)
        )
    }
}
