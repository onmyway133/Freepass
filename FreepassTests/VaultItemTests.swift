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

struct VaultTests {
    @Test("Items and folders written before vaults belong to the default vault")
    func oldPayloadsUseDefaultVault() throws {
        let json = #"{"id":"3F2504E0-4F89-11D3-9A0C-0305E82C3301","kind":"login","title":"Mail"}"#
        let item = try VaultCoding.decoder.decode(VaultItem.self, from: Data(json.utf8))
        #expect(item.vaultID == nil)
        #expect(item.resolvedVaultID == Vault.defaultID)

        let folderJSON = #"{"id":"3F2504E0-4F89-11D3-9A0C-0305E82C3302","name":"Work","createdAt":0}"#
        let folder = try VaultCoding.decoder.decode(Folder.self, from: Data(folderJSON.utf8))
        #expect(folder.resolvedVaultID == Vault.defaultID)
    }

    @Test("Vault id round-trips and unknown emoji fall back")
    func vaultCoding() throws {
        var item = VaultItem(kind: .note, title: "Plan")
        item.vaultID = UUID()
        let data = try VaultCoding.encoder.encode(item)
        #expect(try VaultCoding.decoder.decode(VaultItem.self, from: data).vaultID == item.vaultID)

        let json = #"{"id":"3F2504E0-4F89-11D3-9A0C-0305E82C3303","name":"Work","emoji":"notAnEmoji","tint":"nope"}"#
        let vault = try VaultCoding.decoder.decode(Vault.self, from: Data(json.utf8))
        #expect(vault.emoji == .lockedWithKey)
        #expect(vault.tint == .blue)
    }

    @Test("Default vault always comes first, others oldest first")
    func ordering() {
        let newer = Vault(name: "B", emoji: .rocket, tint: .red, createdAt: Date(timeIntervalSince1970: 200))
        let older = Vault(name: "A", emoji: .gem, tint: .green, createdAt: Date(timeIntervalSince1970: 100))
        let ordered = VaultStore.ordered([newer, older])
        #expect(ordered.map(\.name) == ["Personal", "A", "B"])

        var renamed = Vault.personal
        renamed.name = "Home"
        #expect(VaultStore.ordered([newer, renamed]).first?.name == "Home")
    }

    @Test("The view model filters by the picked vault and puts new items in it")
    @MainActor
    func filtering() async {
        let store = VaultStore()
        let work = Vault(name: "Work", emoji: .briefcase, tint: .purple)
        var a = VaultItem(kind: .login, title: "Home Mail")
        a.vaultID = nil
        var b = VaultItem(kind: .login, title: "Work Mail")
        b.vaultID = work.id
        store.loadForTesting(items: [a, b], vaults: [work])

        let vm = MainViewModel()
        vm.vaultID = work.id
        #expect(vm.visibleItems(in: store).map(\.title) == ["Work Mail"])
        #expect(vm.newItem(kind: .note).vaultID == work.id)
        vm.vaultID = Vault.defaultID
        #expect(vm.visibleItems(in: store).map(\.title) == ["Home Mail"])
        #expect(vm.newItem(kind: .note).vaultID == nil)
        vm.vaultID = nil
        #expect(vm.visibleItems(in: store).count == 2)
    }
}

struct KindTests {
    @Test("Card MM/YY becomes the end of that month")
    func cardExpiry() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let date = try #require(VaultItem.cardExpiryDate("08/27", calendar: calendar))
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        #expect(parts.year == 2027 && parts.month == 8 && parts.day == 31)
        #expect(VaultItem.cardExpiryDate("12/2030", calendar: calendar) != nil)
        #expect(VaultItem.cardExpiryDate("13/27", calendar: calendar) == nil)
        #expect(VaultItem.cardExpiryDate("soon", calendar: calendar) == nil)
    }

    @Test("A card without an expiry date takes it from MM/YY, but never overrides one")
    func fillExpiry() {
        var card = VaultItem(kind: .card)
        card[.cardExpiry] = "08/27"
        card.fillExpiryFromFields()
        #expect(card.expiresAt != nil)

        let manual = Date(timeIntervalSince1970: 0)
        card.expiresAt = manual
        card.fillExpiryFromFields()
        #expect(card.expiresAt == manual)

        var license = VaultItem(kind: .license)
        license.fillExpiryFromFields()
        #expect(license.expiresAt == nil)
    }

    @Test("New kinds: subtitles and primary secrets")
    func newKinds() {
        var license = VaultItem(kind: .license, title: "Final Cut Pro")
        license[.publisher] = "Apple"
        license[.softwareVersion] = "11"
        license[.licenseKey] = "AAAA-BBBB"
        #expect(license.subtitle == "Apple · 11")
        #expect(license.primarySecret?.value == "AAAA-BBBB")

        var bank = VaultItem(kind: .bankAccount)
        bank[.bankName] = "Bank"
        bank[.accountNumber] = "1234567890"
        #expect(bank.subtitle == "Bank •••• 7890")

        var server = VaultItem(kind: .server)
        server[.hostname] = "example.com"
        server[.username] = "deploy"
        #expect(server.subtitle == "deploy@example.com")
    }

    @Test("Search skips license keys and private keys")
    func searchSkipsNewSecrets() {
        var license = VaultItem(kind: .license, title: "Editor")
        license[.licenseKey] = "SECRETKEY"
        license[.extraLicenseKeys] = "OTHERKEY"
        license[.publisher] = "Acme"
        #expect(license.matches(query: "acme"))
        #expect(!license.matches(query: "SECRETKEY"))
        #expect(!license.matches(query: "OTHERKEY"))
    }

    @Test("Date fields round-trip as yyyy-MM-dd")
    func dateFields() {
        var license = VaultItem(kind: .license)
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        license.setFieldDate(.purchaseDate, date)
        #expect(license[.purchaseDate].count == 10)
        #expect(license.fieldDate(.purchaseDate) != nil)
        license.setFieldDate(.purchaseDate, nil)
        #expect(license[.purchaseDate].isEmpty)
    }
}
