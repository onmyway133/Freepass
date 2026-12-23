//
//  VaultBackupTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

struct VaultBackupTests {
    static let passphrase = "correct-horse-battery"

    static var sample: VaultBackup {
        let work = Vault(name: "Office", icon: .briefcase, tint: .teal)
        let folder = Folder(name: "Servers", vaultID: work.id, tint: .red)
        var login = VaultItem(kind: .login, title: "Mail")
        login[.username] = "khoa@example.com"
        login[.password] = "hunter2-hunter2"
        login.vaultID = work.id
        login.folderID = folder.id
        login.tags = ["urgent"]
        login.isFavorite = true
        login.allowsAgentAccess = true
        login.expiresAt = Date(timeIntervalSince1970: 2_000_000_000.25)
        login.updatedAt = Date(timeIntervalSince1970: 1_700_000_000.5)
        login.customFields = [.init(label: "Recovery", value: "abcd-efgh", isSecret: true)]
        var note = VaultItem(kind: .note, title: "Door")
        note.notes = "Code 4711 opens it"
        return VaultBackup(
            vaults: [.personal, work],
            folders: [folder],
            tags: [Tag(name: "urgent", tint: .orange)],
            items: [login, note]
        )
    }

    private static func sealed(_ backup: VaultBackup = sample) throws -> Data {
        try backup.seal(passphrase: passphrase, iterations: 1_000)
    }

    private static func changing(_ data: Data, _ change: (inout [String: Any]) -> Void) throws -> Data {
        var envelope = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        change(&envelope)
        return try JSONSerialization.data(withJSONObject: envelope)
    }

    @Test("Round-trips everything, including ids, dates, and colors")
    func roundTrip() throws {
        let original = Self.sample
        #expect(try VaultBackup.open(Self.sealed(original), passphrase: Self.passphrase) == original)
    }

    @Test("Keeps names and secrets out of the file in plain text")
    func noPlaintext() throws {
        let text = String(decoding: try Self.sealed(), as: UTF8.self)
        for word in ["hunter2-hunter2", "khoa@example.com", "\"Mail\"", "Office", "Servers", "urgent", "4711 opens", "Recovery"] {
            #expect(!text.contains(word))
        }
    }

    @Test("Refuses a wrong or short passphrase")
    func passphrases() throws {
        let data = try Self.sealed()
        #expect(throws: PassphraseSeal.Failure.wrongPassphrase) { try VaultBackup.open(data, passphrase: "wrong-passphrase") }
        #expect(throws: PassphraseSeal.Failure.wrongPassphrase) { try VaultBackup.open(data, passphrase: "") }
        #expect(throws: PassphraseSeal.Failure.passphraseTooShort) { try Self.sample.seal(passphrase: "short") }
    }

    @Test("Refuses a changed file and a newer version")
    func changed() throws {
        let data = try Self.sealed()
        let tampered = try Self.changing(data) { envelope in
            var sealed = Data(base64Encoded: envelope["sealed"] as? String ?? "") ?? Data()
            sealed[sealed.count - 1] ^= 0x01
            envelope["sealed"] = sealed.base64EncodedString()
        }
        #expect(throws: PassphraseSeal.Failure.wrongPassphrase) { try VaultBackup.open(tampered, passphrase: Self.passphrase) }
        let newer = try Self.changing(data) { $0["version"] = 2 }
        #expect(throws: PassphraseSeal.Failure.unsupportedVersion) { try VaultBackup.open(newer, passphrase: Self.passphrase) }
    }

    @Test("Backups and item files don't open as each other")
    func otherFiles() throws {
        let item = try ItemSharing.seal(VaultItem(kind: .note, title: "A"), passphrase: Self.passphrase, iterations: 1_000)
        #expect(throws: PassphraseSeal.Failure.notAFreepassFile(.backup)) { try VaultBackup.open(item, passphrase: Self.passphrase) }
        #expect(throws: PassphraseSeal.Failure.notAFreepassFile(.item)) {
            try ItemSharing.open(Self.sealed(), passphrase: Self.passphrase)
        }
        #expect(throws: PassphraseSeal.Failure.notAFreepassFile(.backup)) {
            try VaultBackup.open(Data("hello".utf8), passphrase: Self.passphrase)
        }
    }

    @Test("Refuses a backup with a record it can't read")
    func unreadableRecord() throws {
        let json = #"{"exportedAt":0,"vaults":[],"folders":[],"tags":[],"items":[{"title":"No id"}]}"#
        let data = try PassphraseSeal.seal(Data(json.utf8), as: .backup, passphrase: Self.passphrase, iterations: 1_000)
        #expect(throws: PassphraseSeal.Failure.damaged) { try VaultBackup.open(data, passphrase: Self.passphrase) }
    }

    @Test("Names the file after the day")
    func fileName() {
        #expect(VaultBackup.fileName(on: Date(timeIntervalSince1970: 1_700_000_000)).hasPrefix("Freepass 2023-11-1"))
        #expect(VaultBackup.fileName().hasSuffix(".freepassbackup"))
    }
}
