//
//  EmptyOrStateView.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

import SwiftUI
import Foundation


struct EmptyOrErrorStateView: View {
    
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let systemImage: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.largeTitle)
                .foregroundStyle(.gray)
                .accessibilityHidden(true)
            
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
