//
//  CurrencyLetterBadge.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 4/12/26.
//

import SwiftUI

struct CurrencyLetterBadgeView: View {
    
    let letter: String
    var backgroundColor: Color = Color(red: 0.82, green: 0.73, blue: 0.95)
    
    var body: some View {
        Text(letter)
            .font(.headline.bold())
            .foregroundStyle(.black)
            .frame(width: 40, height: 40)
            .background(backgroundColor, in: Circle())
            .accessibilityHidden(true)
    }

}
