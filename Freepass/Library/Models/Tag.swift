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
    var createdAt = Date()
}
