//
//  CurrencyModels.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

//  Value types (`struct`) replace Kotlin `Immutable data class`
// No require inherits Equatable, because Hashable inherits Equatable
struct Currency: Sendable, Hashable, Identifiable {
    let code: String
    let name: String
    
    // Computed property: gives SwiftUI stable keys (like Compose `key = { it.code }`)
    var id: String { code }
}
