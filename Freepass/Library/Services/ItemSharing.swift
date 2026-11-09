//
//  ItemSharing.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import CommonCrypto
import CryptoKit
import Foundation
import Security
import UniformTypeIdentifiers

extension UTType {
    nonisolated static let freepassItem = UTType(exportedAs: "com.onmyway133.freepass.item", conformingTo: .data)
}

nonisolated enum ItemSharing {
    static let fileExtension = "freepass"
    static let minimumPassphraseLength = 8
    static let iterations = 600_000

    enum Failure: LocalizedError {
        case notAFreepassFile
        case unsupportedVersion
        case wrongPassphrase
        case passphraseTooShort

        var errorDescription: String? {
            switch self {
            case .notAFreepassFile: "This isn't a Freepass item file."
            case .unsupportedVersion: "This file was made by a newer Freepass. Update the app to open it."
            case .wrongPassphrase: "Wrong passphrase, or the file was changed."
            case .passphraseTooShort: "Use a passphrase of at least \(minimumPassphraseLength) characters."
            }
        }
    }

    private struct Envelope: Codable {
        var format = "freepass-item"
        var version = 1
        var kdf = "pbkdf2-sha256"
        var iterations: Int
        var salt: Data
        var sealed: Data
    }

    static func suggestedPassphrase() -> String {
        var generator = PasswordGenerator()
        generator.style = .passphrase
        generator.wordCount = 5
        return generator.generate()
    }

    static func seal(_ item: VaultItem, passphrase: String, iterations: Int = iterations) throws -> Data {
        guard passphrase.count >= minimumPassphraseLength else { throw Failure.passphraseTooShort }
        var salt = Data(count: 16)
        let status = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        guard status == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
        let key = try deriveKey(passphrase, salt: salt, iterations: iterations)
        let plain = try VaultCoding.encoder.encode(shareable(item))
        guard let sealed = try AES.GCM.seal(plain, using: key).combined else {
            throw CocoaError(.fileWriteUnknown)
        }
        let envelope = Envelope(iterations: iterations, salt: salt, sealed: sealed)
        return try JSONEncoder().encode(envelope)
    }

    static func open(_ data: Data, passphrase: String) throws -> VaultItem {
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              envelope.format == "freepass-item" else {
            throw Failure.notAFreepassFile
        }
        guard envelope.version == 1, envelope.kdf == "pbkdf2-sha256",
              (1...10_000_000).contains(envelope.iterations) else {
            throw Failure.unsupportedVersion
        }
        guard !passphrase.isEmpty else { throw Failure.wrongPassphrase }
        let key = try deriveKey(passphrase, salt: envelope.salt, iterations: envelope.iterations)
        let plain: Data
        do {
            plain = try AES.GCM.open(AES.GCM.SealedBox(combined: envelope.sealed), using: key)
        } catch {
            throw Failure.wrongPassphrase
        }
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

    private static func deriveKey(_ passphrase: String, salt: Data, iterations: Int) throws -> SymmetricKey {
        let password = Array(passphrase.precomposedStringWithCanonicalMapping.utf8)
        var key = [UInt8](repeating: 0, count: 32)
        let status = salt.withUnsafeBytes { saltBytes in
            password.withUnsafeBufferPointer { passwordBytes in
                passwordBytes.baseAddress!.withMemoryRebound(to: CChar.self, capacity: password.count) { passwordPointer in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordPointer, password.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress, salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        &key, key.count
                    )
                }
            }
        }
        guard status == kCCSuccess else { throw CocoaError(.fileReadUnknown) }
        defer { key.withUnsafeMutableBytes { memset_s($0.baseAddress, $0.count, 0, $0.count) } }
        return SymmetricKey(data: key)
    }
}
