//
//  VaultBackup.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct VaultBackup: Codable, Equatable, Sendable {
    static let fileExtension = "freepassbackup"

    var exportedAt = Date()
    var vaults: [Vault]
    var folders: [Folder]
    var tags: [Tag]
    var items: [VaultItem]

    func seal(passphrase: String, iterations: Int = PassphraseSeal.iterations) throws -> Data {
        let plain = try VaultCoding.encoder.encode(self)
        return try PassphraseSeal.seal(plain, as: .backup, passphrase: passphrase, iterations: iterations)
    }

    static func open(_ data: Data, passphrase: String) throws -> VaultBackup {
        let plain = try PassphraseSeal.open(data, as: .backup, passphrase: passphrase)
        do {
            return try VaultCoding.decoder.decode(VaultBackup.self, from: plain)
        } catch {
            throw PassphraseSeal.Failure.damaged
        }
    }

    static func fileName(on date: Date = .now) -> String {
        "Freepass \(VaultItem.fieldDateFormatter().string(from: date)).\(fileExtension)"
    }
}
