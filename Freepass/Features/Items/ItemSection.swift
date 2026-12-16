//
//  ItemSection.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct ItemSection: Identifiable {
    let title: String
    let items: [VaultItem]

    var id: String { title }

    static func sections(of items: [VaultItem]) -> [ItemSection] {
        let sorted = items.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        return [
            ItemSection(title: "Favorites", items: sorted.filter(\.isFavorite)),
            ItemSection(title: "Items", items: sorted.filter { !$0.isFavorite }),
        ].filter { !$0.items.isEmpty }
    }
}
