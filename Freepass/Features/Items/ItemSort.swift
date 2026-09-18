//
//  ItemSort.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated enum ItemSort: String, CaseIterable, Identifiable, Sendable {
    case name
    case modified
    case kind

    var id: Self { self }

    var title: String {
        switch self {
        case .name: "Name"
        case .modified: "Date Modified"
        case .kind: "Category"
        }
    }

    struct Section: Identifiable {
        let id: String
        let title: String
        let items: [VaultItem]
    }

    func sections(of items: [VaultItem], now: Date = .now, calendar: Calendar = .current) -> [Section] {
        switch self {
        case .name:
            let sorted = items.sorted {
                if $0.isFavorite != $1.isFavorite { return $0.isFavorite }
                return $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }
            return group(sorted) { $0.isFavorite ? "Favorites" : "Items" }
        case .modified:
            let sorted = items.sorted { $0.updatedAt > $1.updatedAt }
            return group(sorted) { item in
                if calendar.isDate(item.updatedAt, inSameDayAs: now) { return "Today" }
                let days = calendar.dateComponents([.day], from: item.updatedAt, to: now).day ?? 0
                if days < 7 { return "This Week" }
                if days < 31 { return "This Month" }
                return "Earlier"
            }
        case .kind:
            let order = Dictionary(uniqueKeysWithValues: VaultItem.Kind.allCases.enumerated().map { ($1, $0) })
            let sorted = items.sorted {
                if $0.kind != $1.kind { return order[$0.kind, default: 0] < order[$1.kind, default: 0] }
                return $0.title.localizedStandardCompare($1.title) == .orderedAscending
            }
            return group(sorted) { $0.kind.pluralTitle }
        }
    }

    private func group(_ items: [VaultItem], key: (VaultItem) -> String) -> [Section] {
        var sections: [Section] = []
        var current: (title: String, items: [VaultItem])?
        for item in items {
            let title = key(item)
            if current?.title == title {
                current?.items.append(item)
            } else {
                if let current { sections.append(Section(id: current.title, title: current.title, items: current.items)) }
                current = (title, [item])
            }
        }
        if let current { sections.append(Section(id: current.title, title: current.title, items: current.items)) }
        return sections
    }
}
