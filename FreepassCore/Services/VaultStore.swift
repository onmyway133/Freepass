//
//  VaultStore.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation

@Observable
final class VaultStore {
    static let shared = VaultStore()

    private(set) var items: [VaultItem] = [] { didSet { mutationGeneration += 1 } }
    private(set) var folders: [Folder] = [] { didSet { mutationGeneration += 1 } }
    private(set) var savedTags: [Tag] = [] { didSet { mutationGeneration += 1 } }
    private(set) var vaults: [Vault] = [.personal] { didSet { mutationGeneration += 1 } }
    private(set) var passkeys: [Passkey] = [] { didSet { mutationGeneration += 1 } }
    private(set) var isLoaded = false
    private(set) var unreadableCount = 0
    var errorMessage: String?
    @ObservationIgnored private var mutationGeneration = 0

    private(set) var isDemo = false
    private(set) var storageMode: StorageMode = .iCloud

    enum StorageMode: Equatable {
        case iCloud
        case thisMac
        case loginKeychain
        case demo
    }

    private let keychain: KeychainService
    @ObservationIgnored private var demoHistory: [VaultItem.ID: [ItemRevision]] = [:]

    init(keychain: KeychainService = .shared) {
        self.keychain = keychain
    }

    func load() async {
        do {
            await keychain.setSyncsWithICloud(Settings.shared.syncsWithICloud)
            let itemData = try await keychain.loadAll(.item)
            let folderData = try await keychain.loadAll(.folder)
            let vaultData = try await keychain.loadAll(.vault)
            let tagData = try await keychain.loadAll(.tag)
            let passkeyData = try await keychain.loadAll(.passkey)
            let tags = VaultCoding.decodeAll(Tag.self, from: tagData)
            let storedVaults = VaultCoding.decodeAll(Vault.self, from: vaultData)
            let storedItems = VaultCoding.decodeAll(VaultItem.self, from: itemData)
            let storedFolders = VaultCoding.decodeAll(Folder.self, from: folderData)
            let storedPasskeys = VaultCoding.decodeAll(Passkey.self, from: passkeyData)
            passkeys = storedPasskeys.records
            savedTags = tags.records
            vaults = Self.ordered(storedVaults.records)
            items = storedItems.records
            folders = storedFolders.records
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            unreadableCount = tags.unreadable + storedVaults.unreadable + storedItems.unreadable + storedFolders.unreadable + storedPasskeys.unreadable
            isLoaded = true
            await refreshStorageMode()
            scheduleReminders()
            await applySyncChoice()
            suggestPasskeys()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reloadFromKeychain() async {
        guard isLoaded, !isDemo else { return }
        let generation = mutationGeneration
        guard let itemData = try? await keychain.loadAll(.item),
              let folderData = try? await keychain.loadAll(.folder),
              let vaultData = try? await keychain.loadAll(.vault),
              let tagData = try? await keychain.loadAll(.tag),
              let passkeyData = try? await keychain.loadAll(.passkey) else { return }
        guard generation == mutationGeneration, isLoaded else { return }

        let storedTags = VaultCoding.decodeAll(Tag.self, from: tagData)
        let storedVaults = VaultCoding.decodeAll(Vault.self, from: vaultData)
        let storedItems = VaultCoding.decodeAll(VaultItem.self, from: itemData)
        let storedFolders = VaultCoding.decodeAll(Folder.self, from: folderData)
        let storedPasskeys = VaultCoding.decodeAll(Passkey.self, from: passkeyData)
        let newVaults = Self.ordered(storedVaults.records)
        let newItems = storedItems.records
        let newFolders = storedFolders.records
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let newTags = storedTags.records

        unreadableCount = storedTags.unreadable + storedVaults.unreadable + storedItems.unreadable + storedFolders.unreadable + storedPasskeys.unreadable
        let changesPasskeys = Set(storedPasskeys.records) != Set(passkeys)
        if changesPasskeys { passkeys = storedPasskeys.records }
        if Set(newTags) != Set(savedTags) { savedTags = newTags }
        if newVaults != vaults { vaults = newVaults }
        if newFolders != folders { folders = newFolders }
        if Self.byID(newItems) != Self.byID(items) {
            items = newItems
            scheduleReminders()
        }
        if changesPasskeys { suggestPasskeys() }
    }

    private static func byID(_ items: [VaultItem]) -> [VaultItem.ID: VaultItem] {
        Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private func refreshStorageMode() async {
        if isDemo { storageMode = .demo; return }
        if await !keychain.usesDataProtectionKeychain { storageMode = .loginKeychain; return }
        storageMode = await keychain.syncsWithICloud ? .iCloud : .thisMac
    }

    func clear() {
        items = []
        folders = []
        savedTags = []
        passkeys = []
        vaults = [.personal]
        unreadableCount = 0
        isLoaded = false
        isDemo = false
        demoHistory = [:]
    }

    func backup() -> VaultBackup? {
        guard isLoaded else { return nil }
        let linked = items.flatMap { passkeys(for: $0) }
        return VaultBackup(
            vaults: vaults, folders: folders, tags: savedTags, items: items,
            passkeys: linked.isEmpty ? nil : linked
        )
    }

    #if DEBUG
    func loadForTesting(items: [VaultItem], folders: [Folder] = [], vaults: [Vault] = [], passkeys: [Passkey] = []) {
        self.items = items
        self.passkeys = passkeys
        self.folders = folders
        self.vaults = Self.ordered(vaults)
        isDemo = true
        isLoaded = true
    }
    #endif

    func enterDemo() async {
        guard isLoaded, !isDemo else { return }
        loadDemo()
        await refreshStorageMode()
    }

    func leaveDemo() async {
        guard isDemo else { return }
        isDemo = false
        isLoaded = false
        demoHistory = [:]
        await load()
    }

    func loadDemo() {
        let sample = DemoData.make()
        demoHistory = DemoData.history(for: sample.items)
        items = sample.items
        passkeys = DemoData.passkeys(for: sample.items)
        folders = sample.folders
        savedTags = []
        unreadableCount = 0
        vaults = Self.ordered(sample.vaults)
        isDemo = true
        isLoaded = true
        storageMode = .demo
    }

    func item(id: VaultItem.ID) -> VaultItem? {
        items.first { $0.id == id }
    }

    @discardableResult
    func save(_ item: VaultItem) async -> Bool {
        var item = item
        item.updatedAt = .now
        item.tags = Self.normalizedTags(item.tags)
        do {
            await keychain.setSyncsWithICloud(Settings.shared.syncsWithICloud)
            let data = try VaultCoding.encoder.encode(item)
            if let previous = self.item(id: item.id), !previous.differences(from: item).isEmpty {
                try await record(previous)
            }
            if !isDemo { try await keychain.save(data, id: item.id, record: .item) }
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index] = item
            } else {
                items.append(item)
            }
            await refreshStorageMode()
            scheduleReminders()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func record(_ previous: VaultItem) async throws {
        if isDemo {
            demoHistory[previous.id] = ItemRevision.recording(previous, in: demoHistory[previous.id] ?? [])
            return
        }
        try await keychain.update(id: previous.id, record: .history) { data in
            let stored = data.flatMap { try? VaultCoding.decoder.decode([ItemRevision].self, from: $0) } ?? []
            return try VaultCoding.encoder.encode(ItemRevision.recording(previous, in: stored))
        }
    }

    func revisions(of id: VaultItem.ID) async throws -> [ItemRevision] {
        if isDemo { return demoHistory[id] ?? [] }
        guard let data = try await keychain.load(id: id, record: .history) else { return [] }
        return try VaultCoding.decoder.decode([ItemRevision].self, from: data)
    }

    @discardableResult
    func clearHistory(of id: VaultItem.ID) async -> Bool {
        do {
            if !isDemo { try await keychain.delete(id: id, record: .history) }
            demoHistory[id] = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func delete(_ item: VaultItem) async {
        do {
            if !isDemo {
                try await keychain.delete(id: item.id, record: .item)
                try? await keychain.delete(id: item.id, record: .history)
            }
            demoHistory[item.id] = nil
            items.removeAll { $0.id == item.id }
            scheduleReminders()
            for passkey in passkeys where passkey.itemID == item.id { await delete(passkey) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func importItems(_ plan: ImportPlan, progress: (Int) -> Void) async throws {
        await keychain.setSyncsWithICloud(Settings.shared.syncsWithICloud)
        for folder in plan.folders {
            guard isLoaded else { throw CancellationError() }
            guard await saveFolder(folder) else { throw CocoaError(.fileWriteUnknown) }
        }
        defer {
            if isLoaded { scheduleReminders() }
        }
        var done = 0
        while done < plan.items.count {
            var saved: [VaultItem] = []
            var failure: Error?
            for var item in plan.items[done..<min(done + 50, plan.items.count)] {
                guard isLoaded, !Task.isCancelled else {
                    failure = CancellationError()
                    break
                }
                item.tags = Self.normalizedTags(item.tags)
                do {
                    let data = try VaultCoding.encoder.encode(item)
                    if !isDemo { try await keychain.save(data, id: item.id, record: .item) }
                    saved.append(item)
                } catch {
                    failure = error
                    break
                }
            }
            guard isLoaded else { throw CancellationError() }
            let known = Set(items.map(\.id))
            items += saved.filter { !known.contains($0.id) }
            done += saved.count
            progress(done)
            if let failure { throw failure }
        }
        await refreshStorageMode()
    }

    func restore(_ plan: RestorePlan, progress: (Int) -> Void) async throws {
        await keychain.setSyncsWithICloud(Settings.shared.syncsWithICloud)
        for vault in plan.vaults {
            guard isLoaded else { throw CancellationError() }
            guard await saveVault(vault) else { throw CocoaError(.fileWriteUnknown) }
        }
        for tag in plan.tags {
            guard isLoaded else { throw CancellationError() }
            let data = try VaultCoding.encoder.encode(tag)
            if !isDemo { try await keychain.save(data, id: tag.id, record: .tag) }
            guard isLoaded else { throw CancellationError() }
            savedTags.removeAll { $0.id == tag.id }
            savedTags.append(tag)
        }
        try await importItems(ImportPlan(items: plan.items, folders: plan.folders), progress: progress)
        for passkey in plan.passkeys {
            guard isLoaded else { throw CancellationError() }
            let data = try VaultCoding.encoder.encode(passkey)
            if !isDemo { try await keychain.save(data, id: passkey.id, record: .passkey) }
            passkeys.append(passkey)
        }
        suggestPasskeys()
    }

    func passkeys(for item: VaultItem) -> [Passkey] {
        passkeys.filter { $0.itemID == item.id }.sorted { $0.createdAt < $1.createdAt }
    }

    func passkeyWarning(for item: VaultItem) -> String {
        passkeys(for: item).isEmpty ? "" : " Its passkey is deleted too, so make sure you can sign in another way."
    }

    func delete(_ passkey: Passkey) async {
        do {
            if !isDemo { try await keychain.delete(id: passkey.id, record: .passkey) }
            passkeys.removeAll { $0.id == passkey.id }
            suggestPasskeys()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func suggestPasskeys() {
        guard isLoaded, !isDemo else { return }
        let known = Set(items.map(\.id))
        PasskeyVault.suggest(passkeys.filter { known.contains($0.itemID) })
    }

    func applySyncChoice() async {
        guard isLoaded, !isDemo else { return }
        await keychain.setSyncsWithICloud(Settings.shared.syncsWithICloud)
        try? await keychain.rememberSyncChoice()
    }

    func toggleFavorite(_ item: VaultItem) async {
        var item = item
        item.isFavorite.toggle()
        await save(item)
    }

    var tagCounts: [(tag: String, count: Int)] {
        Self.tagCounts(of: items)
    }

    func tagCounts(in items: [VaultItem]) -> [(tag: String, count: Int)] {
        var result = Self.tagCounts(of: items)
        let used = Set(result.map { $0.tag.lowercased() })
        for tag in savedTags where !used.contains(tag.name.lowercased()) {
            result.append((tag.name, 0))
        }
        return result.sorted { $0.tag.localizedStandardCompare($1.tag) == .orderedAscending }
    }

    var allTagNames: [String] {
        tagCounts(in: items).map(\.tag)
    }

    static func tagCounts(of items: [VaultItem]) -> [(tag: String, count: Int)] {
        var counts: [String: Int] = [:]
        for tag in items.flatMap(\.tags) {
            counts[tag, default: 0] += 1
        }
        return counts
            .map { ($0.key, $0.value) }
            .sorted { $0.0.localizedStandardCompare($1.0) == .orderedAscending }
    }

    static func normalizedTags(_ tags: [String]) -> [String] {
        var seen = Set<String>()
        return tags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }

    func scheduleReminders() {
        guard !isDemo, isLoaded else { return }
        ReminderService.shared.reschedule(items)
    }

    @discardableResult
    func createTag(_ name: String, tint: Vault.Tint? = nil) async -> String? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        if let existing = allTagNames.first(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
            return existing
        }
        let tag = Tag(name: name, tint: tint)
        do {
            let data = try VaultCoding.encoder.encode(tag)
            if !isDemo { try await keychain.save(data, id: tag.id, record: .tag) }
            savedTags.append(tag)
            return name
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func tint(forTag name: String) -> Vault.Tint? {
        savedTags.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }?.tint
    }

    func otherTag(named name: String, than current: String?) -> String? {
        allTagNames.first {
            $0.caseInsensitiveCompare(name) == .orderedSame
                && current?.caseInsensitiveCompare($0) != .orderedSame
        }
    }

    @discardableResult
    func updateTag(_ name: String, to newName: String, tint: Vault.Tint?) async -> Bool {
        let newName = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newName.isEmpty, otherTag(named: newName, than: name) == nil else { return false }

        var records = savedTags.filter { $0.name.caseInsensitiveCompare(name) == .orderedSame }
        if records.isEmpty, tint != nil { records = [Tag(name: newName)] }

        let affected = items.filter { item in
            item.tags.contains { $0.caseInsensitiveCompare(name) == .orderedSame && $0 != newName }
        }
        var changed: [VaultItem] = []
        for original in affected {
            guard var item = item(id: original.id) else { continue }
            let previous = item
            item.tags = item.tags.map { $0.caseInsensitiveCompare(name) == .orderedSame ? newName : $0 }
            guard await save(item) else {
                await restore(changed)
                return false
            }
            changed.append(previous)
        }

        do {
            for var tag in records {
                tag.name = newName
                tag.tint = tint
                let data = try VaultCoding.encoder.encode(tag)
                if !isDemo { try await keychain.save(data, id: tag.id, record: .tag) }
                savedTags.removeAll { $0.id == tag.id }
                savedTags.append(tag)
            }
            return true
        } catch {
            await restore(changed)
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func restore(_ previous: [VaultItem]) async {
        for item in previous { await save(item) }
    }

    func deleteTag(_ name: String) async {
        for var item in items where item.tags.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
            item.tags.removeAll { $0.caseInsensitiveCompare(name) == .orderedSame }
            await save(item)
        }
        for tag in savedTags where tag.name.caseInsensitiveCompare(name) == .orderedSame {
            do {
                if !isDemo { try await keychain.delete(id: tag.id, record: .tag) }
                savedTags.removeAll { $0.id == tag.id }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    @discardableResult
    func saveFolder(_ folder: Folder) async -> Bool {
        do {
            let data = try VaultCoding.encoder.encode(folder)
            if !isDemo { try await keychain.save(data, id: folder.id, record: .folder) }
            if let index = folders.firstIndex(where: { $0.id == folder.id }) {
                folders[index] = folder
            } else {
                folders.append(folder)
            }
            folders.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func deleteFolder(_ folder: Folder) async {
        for var item in items where item.folderID == folder.id {
            item.folderID = nil
            await save(item)
        }
        do {
            if !isDemo { try await keychain.delete(id: folder.id, record: .folder) }
            folders.removeAll { $0.id == folder.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func folders(in vaultID: Vault.ID?) -> [Folder] {
        guard let vaultID else { return folders }
        return folders.filter { $0.resolvedVaultID == vaultID }
    }

    func folder(id: Folder.ID?) -> Folder? {
        guard let id else { return nil }
        return folders.first { $0.id == id }
    }
}

extension VaultStore {
    func vault(id: Vault.ID?) -> Vault? {
        vaults.first { $0.id == (id ?? Vault.defaultID) }
    }

    func items(in vaultID: Vault.ID?) -> [VaultItem] {
        guard let vaultID else { return items }
        return items.filter { $0.resolvedVaultID == vaultID }
    }

    @discardableResult
    func saveVault(_ vault: Vault) async -> Bool {
        do {
            let data = try VaultCoding.encoder.encode(vault)
            if !isDemo { try await keychain.save(data, id: vault.id, record: .vault) }
            var updated = vaults.filter { $0.id != vault.id }
            updated.append(vault)
            vaults = Self.ordered(updated)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func deleteVault(_ vault: Vault) async {
        guard !vault.isDefault else { return }
        for var item in items where item.vaultID == vault.id {
            item.vaultID = nil
            await save(item)
        }
        for var folder in folders where folder.vaultID == vault.id {
            folder.vaultID = nil
            await saveFolder(folder)
        }
        do {
            if !isDemo { try await keychain.delete(id: vault.id, record: .vault) }
            vaults.removeAll { $0.id == vault.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func move(_ item: VaultItem, to vaultID: Vault.ID) async {
        var item = item
        item.vaultID = vaultID == Vault.defaultID ? nil : vaultID
        if let folder = folder(id: item.folderID), folder.resolvedVaultID != vaultID {
            item.folderID = nil
        }
        await save(item)
    }

    nonisolated static func ordered(_ stored: [Vault]) -> [Vault] {
        let unique = Dictionary(stored.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let main = unique[Vault.defaultID] ?? .personal
        let others = unique.values
            .filter { !$0.isDefault }
            .sorted { ($0.createdAt, $0.name) < ($1.createdAt, $1.name) }
        return [main] + others
    }
}
