//
//  ItemHistoryTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

@MainActor
struct ItemHistoryTests {
    private static func login(_ password: String) -> VaultItem {
        var item = VaultItem(kind: .login, title: "Mail")
        item[.password] = password
        return item
    }

    @Test("Saving a change keeps the old version, and restoring can be undone")
    func recordsAndRestores() async throws {
        let store = VaultStore()
        var item = Self.login("first")
        item.customFields = [.init(label: "PIN", value: "1234", isSecret: true)]
        store.loadForTesting(items: [item])

        item[.password] = "second"
        item.customFields = []
        await store.save(item)
        let entry = try #require(await store.history(of: item).first)
        #expect(entry.changed == ["Password", "PIN"])
        #expect(entry.revision.item[.password] == "first")

        var moved = item
        moved.tags = ["work"]
        moved.isFavorite = true
        await store.save(moved)
        #expect(await store.history(of: moved).count == 1)

        #expect(await store.restore(entry.revision, to: item.id))
        let restored = try #require(store.item(id: item.id))
        #expect(restored[.password] == "first")
        #expect(restored.customFields.map(\.value) == ["1234"])
        #expect(restored.tags == ["work"])
        #expect(restored.isFavorite)
        #expect(await store.history(of: restored).first?.revision.item[.password] == "second")
    }

    @Test("Keeps only the latest versions, newest first")
    func limit() {
        var history: [ItemRevision] = []
        for index in 0..<(ItemRevision.limit + 5) {
            history = ItemRevision.recording(
                Self.login("p\(index)"), in: history, at: Date(timeIntervalSince1970: Double(index))
            )
        }
        #expect(history.count == ItemRevision.limit)
        #expect(history.first?.item[.password] == "p\(ItemRevision.limit + 4)")
        #expect(history.last?.item[.password] == "p5")
    }

    @Test("Deleting an item or clearing its history removes the old versions")
    func removal() async throws {
        let store = VaultStore()
        var item = Self.login("first")
        store.loadForTesting(items: [item])
        item[.password] = "second"
        await store.save(item)
        #expect(await store.clearHistory(of: item.id))
        #expect(await store.history(of: item).isEmpty)

        item[.password] = "third"
        await store.save(item)
        await store.delete(item)
        #expect(try await store.revisions(of: item.id).isEmpty)
    }
}
