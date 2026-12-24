//
//  ItemRevision.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct ItemRevision: Identifiable, Hashable, Codable, Sendable {
    static let limit = 20

    var id = UUID()
    var replacedAt = Date()
    var item: VaultItem

    static func recording(_ item: VaultItem, in history: [ItemRevision], at date: Date = .now) -> [ItemRevision] {
        var history = history.sorted { $0.replacedAt > $1.replacedAt }
        if let latest = history.first, latest.item.differences(from: item).isEmpty { history.removeFirst() }
        return Array(([ItemRevision(replacedAt: date, item: item)] + history).prefix(limit))
    }
}

nonisolated extension VaultItem {
    struct Difference: Identifiable, Equatable, Sendable {
        let id: String
        let label: String
        let value: String
        let style: Field.Style
    }

    func differences(from other: VaultItem) -> [Difference] {
        var result: [Difference] = []
        if title != other.title {
            result.append(.init(id: "title", label: "Title", value: title, style: .text))
        }
        for spec in kind.fieldSpecs where self[spec.key] != other[spec.key] {
            result.append(.init(id: spec.key.rawValue, label: spec.label, value: self[spec.key], style: spec.style))
        }
        let mine = Dictionary(customFields.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let theirs = Dictionary(other.customFields.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let added = other.customFields.filter { mine[$0.id] == nil }
        for field in customFields + added where mine[field.id] != theirs[field.id] {
            let isSecret = field.isSecret || theirs[field.id]?.isSecret == true
            result.append(.init(
                id: field.id.uuidString, label: field.label.isEmpty ? "Custom Field" : field.label,
                value: mine[field.id]?.value ?? "", style: isSecret ? .password : .text
            ))
        }
        if notes != other.notes {
            result.append(.init(
                id: "notes", label: kind == .note ? "Note" : "Secure Note",
                value: notes, style: .secretMultiline
            ))
        }
        if expiresAt != other.expiresAt {
            let day = expiresAt.map { Self.fieldDateFormatter().string(from: $0) } ?? ""
            result.append(.init(id: "expiresAt", label: "Expiry Date", value: day, style: .date))
        }
        return result
    }

    func restoringContent(of old: VaultItem) -> VaultItem {
        var item = self
        item.title = old.title
        item.fields = old.fields
        item.customFields = old.customFields
        item.notes = old.notes
        item.expiresAt = old.expiresAt
        return item
    }
}
