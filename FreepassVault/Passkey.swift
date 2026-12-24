//
//  Passkey.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import CryptoKit
import Foundation

nonisolated struct Passkey: Identifiable, Hashable, Codable, Sendable {
    var id = UUID()
    var itemID: VaultItem.ID
    var relyingParty: String
    var userName: String
    var userHandle: Data
    var credentialID: Data
    var privateKey: Data
    var createdAt = Date()

    init(relyingParty: String, userName: String, userHandle: Data, itemID: VaultItem.ID) {
        self.itemID = itemID
        self.relyingParty = relyingParty
        self.userName = userName
        self.userHandle = userHandle
        credentialID = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
        privateKey = P256.Signing.PrivateKey().rawRepresentation
    }
}

nonisolated extension Passkey {
    private struct Flags: OptionSet {
        let rawValue: UInt8

        static let userPresent = Flags(rawValue: 0x01)
        static let userVerified = Flags(rawValue: 0x04)
        static let backupEligible = Flags(rawValue: 0x08)
        static let backedUp = Flags(rawValue: 0x10)
        static let hasCredential = Flags(rawValue: 0x40)
    }

    func attestationObject(isBackedUp: Bool) throws -> Data {
        let publicKey = try P256.Signing.PrivateKey(rawRepresentation: privateKey).publicKey.rawRepresentation
        var auth = authenticatorData(isBackedUp: isBackedUp, extra: .hasCredential)
        auth += Data(count: 16)
        auth += [UInt8(credentialID.count >> 8), UInt8(credentialID.count & 0xff)]
        auth += credentialID
        auth += [0xa5, 0x01, 0x02, 0x03, 0x26, 0x20, 0x01, 0x21, 0x58, 0x20] + publicKey.prefix(32)
        auth += [0x22, 0x58, 0x20] + publicKey.suffix(32)

        var object = Data([0xa3])
        object += [0x63] + Data("fmt".utf8) + [0x64] + Data("none".utf8)
        object += [0x67] + Data("attStmt".utf8) + [0xa0]
        object += [0x68] + Data("authData".utf8) + [0x58, UInt8(auth.count)]
        return object + auth
    }

    func assertion(clientDataHash: Data, isBackedUp: Bool) throws -> (authenticatorData: Data, signature: Data) {
        let auth = authenticatorData(isBackedUp: isBackedUp)
        let key = try P256.Signing.PrivateKey(rawRepresentation: privateKey)
        return (auth, try key.signature(for: auth + clientDataHash).derRepresentation)
    }

    private func authenticatorData(isBackedUp: Bool, extra: Flags = []) -> Data {
        var flags: Flags = [.userPresent, .userVerified, .backupEligible, extra]
        if isBackedUp { flags.insert(.backedUp) }
        return Data(SHA256.hash(data: Data(relyingParty.utf8))) + [flags.rawValue] + Data(count: 4)
    }
}
