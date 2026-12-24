//
//  VaultStore+history.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

extension VaultStore {
    struct HistoryEntry: Identifiable {
        let revision: ItemRevision
        let changed: [String]

        var id: ItemRevision.ID { revision.id }
    }

    func history(of item: VaultItem) async -> [HistoryEntry] {
        do {
            return Self.entries(try await revisions(of: item.id), current: item)
        } catch {
            errorMessage = error.localizedDescription
            return []
        }
    }

    static func entries(_ revisions: [ItemRevision], current: VaultItem) -> [HistoryEntry] {
        var newer = current
        return revisions.sorted { $0.replacedAt > $1.replacedAt }.compactMap { revision in
            let changed = revision.item.differences(from: newer).map(\.label)
            newer = revision.item
            return changed.isEmpty ? nil : HistoryEntry(revision: revision, changed: changed)
        }
    }

    @discardableResult
    func restore(_ revision: ItemRevision, to id: VaultItem.ID) async -> Bool {
        guard let current = item(id: id) else { return false }
        return await save(current.restoringContent(of: revision.item))
    }
}
