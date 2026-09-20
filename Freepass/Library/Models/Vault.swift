//
//  Vault.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

nonisolated struct Vault: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    var emoji: Emoji
    var tint: Tint
    var createdAt = Date()

    static let defaultID = UUID(uuidString: "00000000-0000-0000-0000-00000000F4EE")!

    static var personal: Vault {
        Vault(id: defaultID, name: "Personal", emoji: .house, tint: .blue, createdAt: .distantPast)
    }

    var isDefault: Bool { id == Self.defaultID }

    init(id: UUID = UUID(), name: String, emoji: Emoji, tint: Tint, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.tint = tint
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Vault"
        emoji = (try? c.decode(Emoji.self, forKey: .emoji)) ?? .lockedWithKey
        tint = (try? c.decode(Tint.self, forKey: .tint)) ?? .blue
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
    }

    enum Tint: String, Codable, CaseIterable, Identifiable, Sendable {
        case blue, purple, pink, red, orange, yellow, green, teal, gray

        var id: Self { self }

        var color: Color {
            switch self {
            case .blue: .blue
            case .purple: .purple
            case .pink: .pink
            case .red: .red
            case .orange: .orange
            case .yellow: .yellow
            case .green: .green
            case .teal: .teal
            case .gray: .gray
            }
        }
    }
}

nonisolated extension VaultItem {
    var resolvedVaultID: Vault.ID { vaultID ?? Vault.defaultID }
}

nonisolated extension Folder {
    var resolvedVaultID: Vault.ID { vaultID ?? Vault.defaultID }
}
