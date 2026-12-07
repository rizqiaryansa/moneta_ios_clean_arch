//
//  CurrencyConverterView.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 5/12/26.
//

import SwiftUI
import Foundation

struct CurrencyConverterView: View {
    
    @Bindable var viewModel: CurrencyRateViewModel
    let makeCurrencyListViewModel: () -> CurrencyListViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Currency Converter")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .padding(.vertical)
            
            CurrencyInputBarView(
                amount: Binding(get: { viewModel.amountInput } ,
                                set: { viewModel.updateAmount($0) }
                               ),
                selectedCurrency: viewModel.selectedCurrencyCode,
                onCurrencySelectorTrap: {
                    viewModel.openCurrencySheet()
                }
            )
            
            Text("Conversion rates reference: USD")
                .font(.subheadline)
                .foregroundStyle(.gray)
                .padding(.top, 12)
            
            Button {
                viewModel.fetchRatestTapped()
            } label: {
                Text("Get Rates")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 50)
                    .background(.white, in: Capsule())
            }
            .padding(.top, 16)
            .accessibilityIdentifier("get_rates_button")
            
            Text("Rate List")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.top, 24)
                .padding(.bottom, 8)
            
            rateContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 16)
        .background(Color.black.ignoresSafeArea())
        
        .task {
            viewModel.loadInitialRatesIfNeeded()
        }
        .onDisappear {
            viewModel.cancelPendingTasks()
        }
        .sheet(isPresented: $viewModel.isCurrencySheetPresented) {
            CurrencyListSheetView(
                viewModel: makeCurrencyListViewModel(),
                onCurrencySelected: { selectedCode in
                    viewModel.selectCurrency(selectedCode)
                },
                onDismiss: {
                    viewModel.dismissCurrencySheet()
                }
            )
            .presentationDragIndicator(.visible)
        }
    }
    
    @ViewBuilder
    private var rateContent: some View {
        switch viewModel.rateStatus {
        case .idle, .loading:
            CurrencyShimmerListView()
        case .success(let items):
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(items) { item in
                        CurrencyRateRowView(item: item)
                    }
                }
                .padding(.top, 8)
            }
            .accessibilityIdentifier("currency_rate_list")
            
        case .error(let string):
            EmptyOrErrorStateView(
                title: .oopsSomethingWentWrong,
                subtitle: .tryAgainGetRates,
                systemImage: "exclamationmark.triangle")
        }
    }
}
