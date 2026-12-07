//
//  CurrencyModelContainerFactory.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import SwiftData
import Foundation

enum CurrencyModelContainerFactory {
    static let schema = Schema([
        CurrencyCatalogueRecord.self,
        ExchangeRatesRecord.self
    ])
    
    static func makeContainer(
        isStoredInMemoryOnly: Bool = false,
        url: URL? = nil
    ) throws -> ModelContainer {
        let configuration: ModelConfiguration
        if let url {
            configuration = ModelConfiguration(schema: schema, url: url)
        } else if isStoredInMemoryOnly {
            configuration = ModelConfiguration(
                "inmemory-\(UUID().uuidString)",
                schema: schema,
                isStoredInMemoryOnly: true
            )
        } else {
            configuration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false
            )
        }
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
