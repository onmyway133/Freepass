//
//  ItemSharing.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import UniformTypeIdentifiers

extension UTType {
    nonisolated static let freepassItem = UTType(exportedAs: "com.onmyway133.freepass.item", conformingTo: .data)
}

nonisolated enum ItemSharing {
    static let fileExtension = "freepass"
    static let minimumPassphraseLength = PassphraseSeal.minimumPassphraseLength

    typealias Failure = PassphraseSeal.Failure

    static func suggestedPassphrase() -> String {
        PassphraseSeal.suggestedPassphrase()
    }

    static func seal(_ item: VaultItem, passphrase: String, iterations: Int = PassphraseSeal.iterations) throws -> Data {
        let plain = try VaultCoding.encoder.encode(shareable(item))
        return try PassphraseSeal.seal(plain, as: .item, passphrase: passphrase, iterations: iterations)
    }

    static func open(_ data: Data, passphrase: String) throws -> VaultItem {
        let plain = try PassphraseSeal.open(data, as: .item, passphrase: passphrase)
        var item = try VaultCoding.decoder.decode(VaultItem.self, from: plain)
        item.id = UUID()
        item.createdAt = .now
        item.updatedAt = .now
        return item
    }

    static func writeTemporaryFile(_ item: VaultItem, passphrase: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("Share-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(for: item))
        try seal(item, passphrase: passphrase).write(to: url, options: .atomic)
        return url
    }

    static func fileName(for item: VaultItem) -> String {
        let banned = CharacterSet(charactersIn: "/:\\?%*|\"<>").union(.newlines)
        let base = item.title.components(separatedBy: banned).joined().trimmingCharacters(in: .whitespaces)
        return "\(base.isEmpty ? item.kind.title : base).\(fileExtension)"
    }

    private static func shareable(_ item: VaultItem) -> VaultItem {
        var item = item
        item.folderID = nil
        item.vaultID = nil
        item.isFavorite = false
        item.allowsAgentAccess = false
        return item
    }
}
