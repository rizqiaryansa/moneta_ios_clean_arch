//
//  CurrencyRateApp.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 1/12/26.
//

import SwiftUI

@main
struct CurrencyRateApp: App {
    
    @State private var container = AppContainer.makeDefault()
    
    var body: some Scene {
        WindowGroup {
            CurrencyConverterView(
                viewModel: container.currencyRateViewModel, makeCurrencyListViewModel: {
                    container.makeCurrencyListViewModel()
                }
            )
            .preferredColorScheme(.dark)
        }
    }
}
