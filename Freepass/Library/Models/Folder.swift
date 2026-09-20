//
//  Folder.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct Folder: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var name: String
    var vaultID: UUID?
    var createdAt = Date()
}
