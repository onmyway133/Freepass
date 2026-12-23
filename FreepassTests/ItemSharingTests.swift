//
//  ItemSharingTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

struct ItemSharingTests {
    private static let passphrase = "correct-horse-battery"

    private static var sample: VaultItem {
        var item = VaultItem(kind: .login, title: "Mail")
        item[.username] = "khoa@example.com"
        item[.password] = "hunter2-hunter2"
        item.folderID = UUID()
        item.vaultID = UUID()
        item.isFavorite = true
        item.allowsAgentAccess = true
        item.tags = ["work"]
        return item
    }

    @Test("Round-trips an item as a new entry without vault-only settings")
    func roundTrip() throws {
        let original = Self.sample
        let data = try ItemSharing.seal(original, passphrase: Self.passphrase, iterations: 1_000)
        let opened = try ItemSharing.open(data, passphrase: Self.passphrase)
        #expect(opened.id != original.id)
        #expect(opened.title == "Mail")
        #expect(opened[.password] == "hunter2-hunter2")
        #expect(opened.tags == ["work"])
        #expect(opened.folderID == nil)
        #expect(opened.vaultID == nil)
        #expect(!opened.isFavorite)
        #expect(!opened.allowsAgentAccess)
    }

    @Test("Keeps secrets out of the file in plain text")
    func noPlaintext() throws {
        let data = try ItemSharing.seal(Self.sample, passphrase: Self.passphrase, iterations: 1_000)
        let text = String(decoding: data, as: UTF8.self)
        #expect(!text.contains("hunter2"))
        #expect(!text.contains("khoa@example.com"))
        #expect(!text.contains("Mail"))
    }

    @Test("Refuses a wrong passphrase")
    func wrongPassphrase() throws {
        let data = try ItemSharing.seal(Self.sample, passphrase: Self.passphrase, iterations: 1_000)
        #expect(throws: ItemSharing.Failure.self) { try ItemSharing.open(data, passphrase: "wrong-passphrase") }
        #expect(throws: ItemSharing.Failure.self) { try ItemSharing.open(data, passphrase: "") }
    }

    @Test("Refuses a changed file")
    func tampered() throws {
        let data = try ItemSharing.seal(Self.sample, passphrase: Self.passphrase, iterations: 1_000)
        var envelope = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var sealed = try #require(Data(base64Encoded: envelope["sealed"] as? String ?? ""))
        sealed[sealed.count - 1] ^= 0x01
        envelope["sealed"] = sealed.base64EncodedString()
        let changed = try JSONSerialization.data(withJSONObject: envelope)
        #expect(throws: ItemSharing.Failure.self) { try ItemSharing.open(changed, passphrase: Self.passphrase) }
    }

    @Test("Refuses short passphrases and files that aren't Freepass items")
    func rejects() {
        #expect(throws: ItemSharing.Failure.self) { try ItemSharing.seal(Self.sample, passphrase: "short") }
        #expect(throws: ItemSharing.Failure.self) { try ItemSharing.open(Data("hello".utf8), passphrase: Self.passphrase) }
    }

    @Test("Names the file after the item, without path characters")
    func fileName() {
        #expect(ItemSharing.fileName(for: VaultItem(kind: .login, title: "a/b: c")) == "ab c.freepass")
        #expect(ItemSharing.fileName(for: VaultItem(kind: .note)) == "\(VaultItem.Kind.note.title).freepass")
    }

    @Test("Suggests a passphrase long enough to seal with")
    func suggested() {
        #expect(ItemSharing.suggestedPassphrase().count >= ItemSharing.minimumPassphraseLength)
    }

    @Test("Opens a file sealed by Freepass 1.0.4")
    func olderFile() throws {
        let file = #"{"salt":"ltf5Y7wg7zSC9fNpzCko6Q==","version":1,"kdf":"pbkdf2-sha256","iterations":1000,"sealed":"QufHuUm5F0Fr68pif4QtGVdJtzN9aDjo3psc\/7KYV\/WNTcATOj4YZXziZSykd5exJ4tFXC\/GaA+XpXShsjTQ6tZLoJHixoE38jPk5y0PwNbFpBYsFK9H\/vDBrhXriOqzChiDoVh8rEDmdiyqUAJ8OhASRMpVdnd485LRCFMUxjihqC29T\/lxrJl03k+7lELDS73V34RFM5eo3orZC0mQfq1drwV9HDTidLWhpKn9ow\/nygwnO+taWm26BuIviYazkSOEOIE8+aKXbuNj0Vk2oTyDYw+\/pBqzU6ffIPlRL8\/aUZFO8JYg9Qpb\/xEF3A5ClPctlyv6URl3JMVWZQlA9hEvCNWZnBoysKTLEjrVXfUdapcOqmuZuahcnLt0fE3k3GwT","format":"freepass-item"}"#
        let opened = try ItemSharing.open(Data(file.utf8), passphrase: Self.passphrase)
        #expect(opened.title == "Mail")
        #expect(opened[.password] == "hunter2-hunter2")
        #expect(opened.tags == ["work"])
    }
}
