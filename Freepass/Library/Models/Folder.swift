//
//  Folder.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

nonisolated struct Folder: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    var vaultID: UUID?
    var tint: Vault.Tint?
    var createdAt = Date()
}

nonisolated extension Folder {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        vaultID = try c.decodeIfPresent(UUID.self, forKey: .vaultID)
        tint = try? c.decode(Vault.Tint.self, forKey: .tint)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }

    var color: Color { (tint ?? .blue).color }
}
