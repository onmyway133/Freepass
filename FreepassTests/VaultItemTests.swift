//
//  VaultItemTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

struct VaultItemTests {
    @Test("Payload round-trips through JSON")
    func roundTrip() throws {
        var item = VaultItem(kind: .apiCredential, title: "OpenAI")
        item[.apiKey] = "sk-test"
        item[.envVariable] = "OPENAI_API_KEY"
        item.tags = ["work"]
        item.expiresAt = Date(timeIntervalSince1970: 2_000_000_000)
        item.allowsAgentAccess = true

        let data = try VaultCoding.encoder.encode(item)
        let decoded = try VaultCoding.decoder.decode(VaultItem.self, from: data)
        #expect(decoded == item)
    }

    @Test("Old payloads without new keys still decode")
    func decodesMinimalPayload() throws {
        let json = #"{"id":"3F2504E0-4F89-11D3-9A0C-0305E82C3301","kind":"login","title":"Mail"}"#
        let item = try VaultCoding.decoder.decode(VaultItem.self, from: Data(json.utf8))
        #expect(item.title == "Mail")
        #expect(item.allowsAgentAccess == false)
        #expect(item.expiresAt == nil)
    }

    @Test("Expiry status: expired, soon, valid")
    func expiry() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var item = VaultItem(kind: .apiCredential)
        #expect(item.expiryStatus(now: now) == .none)

        item.expiresAt = now.addingTimeInterval(-60)
        #expect(item.expiryStatus(now: now) == .expired)

        item.expiresAt = now.addingTimeInterval(3 * 86_400)
        #expect(item.expiryStatus(now: now) == .expiringSoon(days: 3))

        item.expiresAt = now.addingTimeInterval(60 * 86_400)
        #expect(item.expiryStatus(now: now) == .valid)
    }

    @Test("Search matches visible fields but never secrets")
    func searchSkipsSecrets() {
        var item = VaultItem(kind: .login, title: "GitHub")
        item[.username] = "khoa"
        item[.password] = "hunter2"
        #expect(item.matches(query: "git kho"))
        #expect(!item.matches(query: "hunter2"))
    }

    @Test("Tags are trimmed and de-duplicated case-insensitively")
    func tags() {
        #expect(VaultStore.normalizedTags([" Work", "work", "", "Home "]) == ["Work", "Home"])
    }
}

struct ItemSortTests {
    @Test("Name sort puts favorites in their own first section")
    func nameSections() {
        var b = VaultItem(kind: .login, title: "Beta")
        b.isFavorite = true
        let a = VaultItem(kind: .login, title: "alpha")
        let c = VaultItem(kind: .note, title: "Charlie")
        let sections = ItemSort.name.sections(of: [c, a, b])
        #expect(sections.map(\.title) == ["Favorites", "Items"])
        #expect(sections[1].items.map(\.title) == ["alpha", "Charlie"])
    }

    @Test("Category sort follows the kind order")
    func kindSections() {
        let note = VaultItem(kind: .note, title: "N")
        let login = VaultItem(kind: .login, title: "L")
        #expect(ItemSort.kind.sections(of: [note, login]).map(\.title) == ["Logins", "Secure Notes"])
    }
}
