//
//  Tag.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct Tag: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    var tint: Vault.Tint?
    var createdAt = Date()
}

nonisolated extension Tag {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        tint = try? c.decode(Vault.Tint.self, forKey: .tint)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }
}
