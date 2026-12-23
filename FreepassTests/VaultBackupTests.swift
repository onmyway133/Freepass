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

    @Test("Counts stored entries it can't read")
    func unreadableCount() throws {
        let good = try VaultCoding.encoder.encode(Freepass.Tag(name: "work"))
        let result = VaultCoding.decodeAll(Freepass.Tag.self, from: [good, Data("{}".utf8), good, Data("x".utf8)])
        #expect(result.records.map(\.name) == ["work", "work"])
        #expect(result.unreadable == 2)
    }

    @Test("The store backs up every vault, and nothing once it's locked")
    @MainActor
    func storeBackup() {
        let sample = Self.sample
        let store = VaultStore()
        #expect(store.backup() == nil)
        store.loadForTesting(items: sample.items, folders: sample.folders, vaults: sample.vaults)
        #expect(store.backup()?.items == sample.items)
        #expect(store.backup()?.vaults == sample.vaults)
        #expect(store.backup()?.folders == sample.folders)
        store.clear()
        #expect(store.backup() == nil)
    }

    @Test("Writes a file that opens again, and fails when it can't be saved")
    func writing() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let sample = Self.sample
        let url = folder.appending(path: VaultBackup.fileName())
        try await ExportModel.write(sample, to: url, passphrase: Self.passphrase, iterations: 1_000)
        #expect(try VaultBackup.open(Data(contentsOf: url), passphrase: Self.passphrase) == sample)
        let missing = folder.appending(path: "missing/a.freepassbackup")
        await #expect(throws: (any Error).self) {
            try await ExportModel.write(sample, to: missing, passphrase: Self.passphrase, iterations: 1_000)
        }
    }

    @Test("Names the file after the day")
    func fileName() {
        #expect(VaultBackup.fileName(on: Date(timeIntervalSince1970: 1_700_000_000)).hasPrefix("Freepass 2023-11-1"))
        #expect(VaultBackup.fileName().hasSuffix(".freepassbackup"))
    }
}
