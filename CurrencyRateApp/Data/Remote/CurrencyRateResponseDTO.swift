//
//  CurrencyRateResponseDTO.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

// `Decodable` is synthesized at compile time (no rumtime reflection like `Android Gson`).
struct CurrencyRateResponseDTO: Decodable, Sendable, Equatable {
    let rates: [String: Double]
    
    //Explicit `CodingKeys` mirrors Gson`s `@SerializedName("rates")`.
    enum CodingKeys: String, CodingKey {
        case rates
    }
}
