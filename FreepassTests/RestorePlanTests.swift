//
//  RestorePlanTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

@MainActor
struct RestorePlanTests {
    private static let empty = VaultBackup(vaults: [.personal], folders: [], tags: [], items: [])

    @Test("Restoring into an empty store gives everything back, and a second time adds nothing")
    func emptyStore() async throws {
        let sample = VaultBackupTests.sample
        let store = VaultStore()
        store.loadForTesting(items: [])
        try await store.restore(RestorePlan(sample, into: try #require(store.backup()))) { _ in }
        let restored = try #require(store.backup())
        #expect(restored.items == sample.items)
        #expect(restored.vaults == sample.vaults)
        #expect(restored.folders == sample.folders)
        #expect(restored.tags == sample.tags)

        let again = RestorePlan(sample, into: restored)
        #expect(again.isEmpty)
        #expect(again.identical == sample.items.count)
        #expect(again.kept == 0)
    }

    @Test("Keeps an item that differs and counts it")
    func differing() async throws {
        let sample = VaultBackupTests.sample
        var changed = sample.items[0]
        changed[.password] = "newer-password"
        let store = VaultStore()
        store.loadForTesting(items: [changed], folders: sample.folders, vaults: sample.vaults)
        let plan = RestorePlan(sample, into: try #require(store.backup()))
        #expect(plan.kept == 1)
        #expect(plan.items.map(\.title) == ["Door"])
        try await store.restore(plan) { _ in }
        #expect(store.item(id: changed.id) == changed)
    }

    @Test("Reuses a folder with the same name, only in the same vault")
    func folders() {
        let sample = VaultBackupTests.sample
        let same = Folder(name: "servers", vaultID: sample.folders[0].vaultID)
        var current = Self.empty
        current.folders = [same]
        let plan = RestorePlan(sample, into: current)
        #expect(plan.folders.isEmpty)
        #expect(plan.items[0].folderID == same.id)

        current.folders = [Folder(name: "Servers")]
        #expect(RestorePlan(sample, into: current).folders == sample.folders)
    }

    @Test("Keeps the current color of a tag with the same name")
    func tags() {
        var current = Self.empty
        current.tags = [Freepass.Tag(name: "URGENT", tint: .green)]
        #expect(RestorePlan(VaultBackupTests.sample, into: current).tags.isEmpty)
    }

    @Test("Restores a customized Personal vault only over an untouched one")
    func personal() {
        let home = Vault(id: Vault.defaultID, name: "Home", icon: .heart, tint: .pink, createdAt: .distantPast)
        let mine = Vault(id: Vault.defaultID, name: "Mine", icon: .star, tint: .red, createdAt: .distantPast)
        var backup = Self.empty
        backup.vaults = [home]
        #expect(RestorePlan(backup, into: Self.empty).vaults == [home])
        var current = Self.empty
        current.vaults = [mine]
        #expect(RestorePlan(backup, into: current).vaults.isEmpty)
    }

    @Test("Clears links to folders and vaults that exist nowhere")
    func missingLinks() {
        var item = VaultItem(kind: .note, title: "Lost")
        item.folderID = UUID()
        item.vaultID = UUID()
        var backup = Self.empty
        backup.items = [item]
        backup.folders = [Folder(name: "Loose", vaultID: UUID())]
        let plan = RestorePlan(backup, into: Self.empty)
        #expect(plan.items[0].folderID == nil)
        #expect(plan.items[0].vaultID == nil)
        #expect(plan.folders[0].vaultID == nil)
    }

    @Test("A locked store saves nothing")
    func locked() async {
        let store = VaultStore()
        let plan = RestorePlan(VaultBackupTests.sample, into: Self.empty)
        await #expect(throws: CancellationError.self) { try await store.restore(plan) { _ in } }
        #expect(store.items.isEmpty)
    }
}
