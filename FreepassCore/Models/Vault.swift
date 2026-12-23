//
//  Vault.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

nonisolated struct Vault: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    var icon: Icon
    var tint: Tint
    var createdAt = Date()

    static let defaultID = UUID(uuidString: "00000000-0000-0000-0000-00000000F4EE")!

    static var personal: Vault {
        Vault(id: defaultID, name: "Personal", icon: .house, tint: .blue, createdAt: .distantPast)
    }

    var isDefault: Bool { id == Self.defaultID }

    init(id: UUID = UUID(), name: String, icon: Icon, tint: Tint, createdAt: Date = .now) {
        self.id = id
        self.name = name
        self.icon = icon
        self.tint = tint
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Vault"
        icon = (try? c.decode(Icon.self, forKey: .icon)) ?? .lock
        tint = (try? c.decode(Tint.self, forKey: .tint)) ?? .blue
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
    }

    enum Icon: String, Codable, CaseIterable, Identifiable, Sendable {
        case house, briefcase, family, heart, star, lock, shield, globe, airplane, car, cart, gift
        case graduation, game, leaf, flame, bolt, paw, hammer, paintbrush, book, money, bank, archive

        var id: Self { self }

        var symbol: SFSymbol {
            switch self {
            case .house: .houseFill
            case .briefcase: .briefcaseFill
            case .family: .person2Fill
            case .heart: .heartFill
            case .star: .starFill
            case .lock: .lockFill
            case .shield: .shieldFill
            case .globe: .globe
            case .airplane: .airplane
            case .car: .carFill
            case .cart: .cartFill
            case .gift: .giftFill
            case .graduation: .graduationcapFill
            case .game: .gamecontrollerFill
            case .leaf: .leafFill
            case .flame: .flameFill
            case .bolt: .boltFill
            case .paw: .pawprintFill
            case .hammer: .hammerFill
            case .paintbrush: .paintbrushFill
            case .book: .bookFill
            case .money: .dollarsignCircleFill
            case .bank: .buildingColumnsFill
            case .archive: .archiveboxFill
            }
        }
    }

    enum Tint: String, Codable, CaseIterable, Identifiable, Sendable {
        case blue, purple, pink, red, orange, yellow, green, teal, gray

        var id: Self { self }

        var title: String { rawValue.capitalized }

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
