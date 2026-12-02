//
//  WallClock.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 2/12/26.
//

import Foundation

protocol WallClock: Sendable {
    func now() -> Date
}

// Production wall clock backed by the system clock.
// Value type (`struct`) with no mutable state -> implicitly thread-safe & `Sendable`.
struct SystemWallClock: WallClock {
    func now() -> Date {
        Date()
    }
}
