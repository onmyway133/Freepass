//
//  PasskeyTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import CryptoKit
import Foundation
import Testing
@testable import Freepass

struct PasskeyTests {
    private static func login(_ website: String, _ username: String) -> VaultItem {
        var item = VaultItem(kind: .login, title: website)
        item[.website] = website
        item[.username] = username
        return item
    }

    @Test("An assertion verifies with the public key in the attestation")
    func signs() throws {
        let passkey = Passkey(relyingParty: "example.com", userName: "a", userHandle: Data([1]), itemID: UUID())
        let object = try passkey.attestationObject(isBackedUp: true)
        let auth = Data(object.suffix(164))
        #expect(object.prefix(5) == Data([0xa3, 0x63]) + Data("fmt".utf8))
        #expect(auth.prefix(32) == Data(SHA256.hash(data: Data("example.com".utf8))))
        #expect(auth[auth.startIndex + 32] == 0x5d)
        #expect(auth.dropFirst(55).prefix(32) == passkey.credentialID)

        let raw = Data(auth.suffix(67).prefix(32) + auth.suffix(32))
        let key = try P256.Signing.PublicKey(rawRepresentation: raw)
        let hash = Data(SHA256.hash(data: Data("challenge".utf8)))
        let result = try passkey.assertion(clientDataHash: hash, isBackedUp: false)
        #expect(result.authenticatorData.count == 37)
        #expect(result.authenticatorData[32] == 0x0d)
        let signature = try P256.Signing.ECDSASignature(derRepresentation: result.signature)
        #expect(key.isValidSignature(signature, for: result.authenticatorData + hash))
    }

    @Test("A new passkey joins the login for the same account and site only")
    func matching() {
        let right = Self.login("https://accounts.example.com/login", "Khoa")
        let items = [Self.login("example.com", "other"), Self.login("notexample.com", "khoa"), right]
        #expect(PasskeyVault.login(for: "example.com", userName: "khoa", in: items) == right)
        #expect(PasskeyVault.login(for: "example.org", userName: "khoa", in: items) == nil)
    }

    @Test("Backups carry passkeys, and restoring adds only the missing ones")
    @MainActor
    func backup() async throws {
        let login = Self.login("example.com", "khoa")
        let passkey = Passkey(relyingParty: "example.com", userName: "khoa", userHandle: Data([1]), itemID: login.id)
        let orphan = Passkey(relyingParty: "example.org", userName: "khoa", userHandle: Data([1]), itemID: UUID())
        let store = VaultStore()
        store.loadForTesting(items: [login], passkeys: [passkey, orphan])
        let backup = try #require(store.backup())
        #expect(backup.passkeys == [passkey])

        await store.delete(login)
        #expect(!store.passkeys.contains(passkey))
        try await store.restore(RestorePlan(backup, into: try #require(store.backup()))) { _ in }
        #expect(store.passkeys(for: login) == [passkey])
        #expect(RestorePlan(backup, into: try #require(store.backup())).isEmpty)
    }

    @Test("Backups made before passkeys still open")
    func oldBackup() throws {
        let json = #"{"exportedAt":0,"vaults":[],"folders":[],"tags":[],"items":[]}"#
        #expect(try VaultCoding.decoder.decode(VaultBackup.self, from: Data(json.utf8)).passkeys == nil)
    }
}
