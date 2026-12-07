//
//  CurrencyListSheetView.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 7/12/26.
//

import SwiftUI
import Foundation

struct CurrencyListSheetView: View {
    
    @State private var viewModel: CurrencyListViewModel
    let onCurrencySelected: (String) -> Void
    let onDismiss: () -> Void
    
    init(
        viewModel: CurrencyListViewModel,
        onCurrencySelected: @escaping (String) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onCurrencySelected = onCurrencySelected
        self.onDismiss = onDismiss
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row
            HStack(spacing: 8) {
                Button(action: onDismiss) {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Back")
                .accessibilityIdentifier("currency_picker_back_button")
                
                Text("Change currency")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                
                Spacer()
            }
            
            // Search bar
            HStack(spacing: 8) {
                TextField("",
                          text: Binding(
                            get: { viewModel.searchQuery },
                            set: { viewModel.updateSearchQuery($0) }
                          ),
                          prompt: Text("Search currency or country").foregroundStyle(.gray)
                )
                .foregroundStyle(.white)
                .tint(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityIdentifier("currency_search_input")
                
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(red: 0.17, green: 0.17, blue: 0.18), in: RoundedRectangle(cornerRadius: 8))
            .padding(.top, 8)
            
            pickerContent
                .padding(.top, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(16)
        .background(Color.black.ignoresSafeArea())
        .task {
            viewModel.loadInitialCurrenciesIfNeeded()
        }
        .onDisappear {
            viewModel.cancelPendingTasks()
        }
    }
    
    @ViewBuilder
    private var pickerContent: some View {
        switch viewModel.listStatus {
        case .idle, .loading:
            CurrencyShimmerListView()
            
        case .success(let currencies):
            if currencies.isEmpty {
                EmptyOrErrorStateView(
                    title: .currencyNotFound,
                    subtitle: .trySearchingAnotherCurrency,
                    systemImage: "exclamationmark.triangle")
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(currencies) { currency in
                            CurrencyPickerRowView(currency: currency) {
                                onCurrencySelected(currency.currencyCode)
                            }
                        }
                    }
                }
                .accessibilityIdentifier("currency_picker_list")
            }
        case .error(let string):
            EmptyOrErrorStateView(
                title: .currencyNotFound,
                subtitle: .trySearchingAnotherCurrency,
                systemImage: "exclamationmark.triangle")
        }
        }
    }
    
private struct CurrencyPickerRowView: View {
    let currency: CurrencyCountryUiModel
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                CurrencyLetterBadgeView(
                    letter: currency.countryLetter,
                    backgroundColor: Color(red: 0.70, green: 0.62, blue: 0.86)
                )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(currency.currencyCode)
                        .font(.body.bold())
                        .foregroundStyle(.white)
                    
                    Text(currency.countryName)
                        .font(.subheadline)
                        .foregroundStyle(.gray)
                }
                
                Spacer()
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("currency_picker_row_\(currency.currencyCode)")
    }
    
}
