//
//  PassphraseSeal.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import CommonCrypto
import CryptoKit
import Foundation
import Security

nonisolated enum PassphraseSeal {
    static let minimumPassphraseLength = 8
    static let iterations = 600_000

    enum Format: String, Sendable {
        case item = "freepass-item"
        case backup = "freepass-backup"
    }

    enum Failure: LocalizedError, Equatable {
        case notAFreepassFile(Format)
        case unsupportedVersion
        case wrongPassphrase
        case passphraseTooShort
        case damaged

        var errorDescription: String? {
            switch self {
            case .notAFreepassFile(.item): "This isn't a Freepass item file."
            case .notAFreepassFile(.backup): "This isn't a Freepass backup."
            case .unsupportedVersion: "This file was made by a newer Freepass. Update the app to open it."
            case .wrongPassphrase: "Wrong passphrase, or the file was changed."
            case .passphraseTooShort: "Use a passphrase of at least \(minimumPassphraseLength) characters."
            case .damaged: "Some of the data in this file can't be read."
            }
        }
    }

    private struct Envelope: Codable {
        var format: String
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

    static func seal(_ plain: Data, as format: Format, passphrase: String, iterations: Int = iterations) throws -> Data {
        guard passphrase.count >= minimumPassphraseLength else { throw Failure.passphraseTooShort }
        var salt = Data(count: 16)
        let status = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        guard status == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
        let key = try deriveKey(passphrase, salt: salt, iterations: iterations)
        guard let sealed = try AES.GCM.seal(plain, using: key).combined else {
            throw CocoaError(.fileWriteUnknown)
        }
        let envelope = Envelope(format: format.rawValue, iterations: iterations, salt: salt, sealed: sealed)
        return try JSONEncoder().encode(envelope)
    }

    static func open(_ data: Data, as format: Format, passphrase: String) throws -> Data {
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              envelope.format == format.rawValue else {
            throw Failure.notAFreepassFile(format)
        }
        guard envelope.version == 1, envelope.kdf == "pbkdf2-sha256",
              (1...10_000_000).contains(envelope.iterations) else {
            throw Failure.unsupportedVersion
        }
        guard !passphrase.isEmpty else { throw Failure.wrongPassphrase }
        let key = try deriveKey(passphrase, salt: envelope.salt, iterations: envelope.iterations)
        do {
            return try AES.GCM.open(AES.GCM.SealedBox(combined: envelope.sealed), using: key)
        } catch {
            throw Failure.wrongPassphrase
        }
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
