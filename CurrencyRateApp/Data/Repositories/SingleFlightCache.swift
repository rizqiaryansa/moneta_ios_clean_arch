//
//  SingleFlightCache.swift
//  CurrencyRateApp
//
//  Created by Rizqi Aryansa on 3/12/26.
//

import Foundation

actor SingleFlightCache<Item: Sendable> {
    
    private struct InFlightRefresh {
        let id: UUID
        let task: Task<[Item], Error>
        var waiterIDs: Set<UUID>
    }
    
    private let clock: any WallClock
    private let ttl: TimeInterval
    
    private let readLocal: @Sendable () async throws -> CachedPayload<Item>?
    private let fetchRemote: @Sendable () async throws -> [Item]
    private let saveLocal: @Sendable (CachedPayload<Item>) async throws -> Void
    
    private var inFlight: InFlightRefresh?
    
    init(clock: any WallClock,
         ttl: TimeInterval,
         readLocal: @Sendable @escaping () async throws -> CachedPayload<Item>?,
         fetchRemote: @Sendable @escaping () async throws -> [Item],
         saveLocal: @Sendable @escaping (CachedPayload<Item>) async throws -> Void
    ) {
        self.clock = clock
        self.ttl = ttl
        self.readLocal = readLocal
        self.fetchRemote = fetchRemote
        self.saveLocal = saveLocal
    }
    
    func load() async throws -> [Item] {
        try Task.checkCancellation()
        
        // Step 1: If a refresh is already running, join it (re-entrancy safe!).
        if let existing = inFlight {
            return try await join(refreshID: existing.id, task: existing.task)
        }
        
        // Step 2: Read local SwiftData snapshot
        let cached = try await readLocal()
        
        // Step 3: Revalidate state AFTER `await` (another caller may have started a refresh!).
        try Task.checkCancellation()
        
        if let existing = inFlight {
            return try await join(refreshID: existing.id, task: existing.task)
        }
        
        if let cached,
           CurrencyDataMapper.isFresh(
            updatedAt: cached.updatedAt,
            hasItems: !cached.items.isEmpty,
            now: clock.now(),
            ttl: ttl
           ) {
            return cached.items
        }
        
        // Step 4: Start one shared refresh task for this cache path.
        let refreshID = UUID()
        let staleItems = cached?.items ?? []
        let fetchRemote = self.fetchRemote
        let saveLocal = self.saveLocal
        let clock = self.clock
        
        let task = Task<[Item], Error> {
            do {
                try Task.checkCancellation()
                let freshItems = try await fetchRemote()
                try Task.checkCancellation()
                
                let freshPayload = CachedPayload(
                    updatedAt: clock.now(),
                    items: freshItems
                )
                
                try await saveLocal(freshPayload)
                
                return freshItems
            } catch {
                // Never hide cancellation behind stale cache
                if Self.isCancellationError(error) {
                    throw error
                }
                
                if !staleItems.isEmpty {
                    return staleItems
                }
                throw error
            }
        }
        
        let waiterID = UUID()
        inFlight = InFlightRefresh(id: refreshID, task: task, waiterIDs: [waiterID])
        
        return try await awaitTask(refreshID: refreshID, waiterID: waiterID, task: task)
    }
    
    private func join(refreshID: UUID, task: Task<[Item], Error>) async throws -> [Item] {
        
        let waiterID = UUID()
        if inFlight?.id == refreshID {
            inFlight?.waiterIDs.insert(waiterID)
        }
        return try await awaitTask(refreshID: refreshID,
                                   waiterID: waiterID,
                                   task: task
        )
    }
    
    private func awaitTask(
        refreshID: UUID,
        waiterID: UUID,
        task: Task<[Item], Error>
    ) async throws -> [Item] {
        
        defer {
            finishWaiter(waiterID, for: refreshID)
        }
        
        let result = try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            Task {
                await self.cancelWaiter(waiterID, for: refreshID)
            }
        }
        
        try Task.checkCancellation()
        return result
    }
    
    private func finishWaiter(_ waiterID: UUID, for refreshID: UUID) {
        guard inFlight?.id == refreshID else { return }
        inFlight?.waiterIDs.remove(waiterID)
        if inFlight?.waiterIDs.isEmpty == true {
            inFlight = nil
        }
    }
    
    private func cancelWaiter(_ waiterID: UUID, for refreshID: UUID) {
        guard inFlight?.id == refreshID else { return }
        inFlight?.waiterIDs.remove(waiterID)
        
        if inFlight?.waiterIDs.isEmpty == true {
            inFlight?.task.cancel()
            inFlight = nil
        }
    }
    
    private static func isCancellationError(_ error: Error) -> Bool {
        
        if error is CancellationError {
            return true
        }
        
        if let urlError = error as? URLError, urlError.code == .cancelled {
            return true
        }
        
        return false
    }
}
