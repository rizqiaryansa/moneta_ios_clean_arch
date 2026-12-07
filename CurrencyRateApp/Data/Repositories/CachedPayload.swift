//
//  CachePayload.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

struct CachedPayload<Item: Sendable>: Sendable {
    let updatedAt: Date
    let items: [Item]
}
