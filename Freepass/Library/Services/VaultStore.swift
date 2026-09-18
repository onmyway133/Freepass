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

    private(set) var items: [VaultItem] = []
    private(set) var folders: [Folder] = []
    private(set) var isLoaded = false
    var errorMessage: String?

    private(set) var isDemo = false
    private(set) var storageMode: StorageMode = .iCloud

    enum StorageMode: Equatable {
        case iCloud
        case thisMac
        case loginKeychain
        case demo
    }

    private let keychain: KeychainService

    init(keychain: KeychainService = .shared) {
        self.keychain = keychain
    }

    func load() async {
        do {
            await keychain.setSyncsWithICloud(Settings.shared.syncsWithICloud)
            let itemData = try await keychain.loadAll(.item)
            let folderData = try await keychain.loadAll(.folder)
            items = itemData.compactMap { try? VaultCoding.decoder.decode(VaultItem.self, from: $0) }
            folders = folderData
                .compactMap { try? VaultCoding.decoder.decode(Folder.self, from: $0) }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            isLoaded = true
            await refreshStorageMode()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func refreshStorageMode() async {
        if isDemo { storageMode = .demo; return }
        if await !keychain.usesDataProtectionKeychain { storageMode = .loginKeychain; return }
        storageMode = await keychain.syncsWithICloud ? .iCloud : .thisMac
    }

    func clear() {
        items = []
        folders = []
        isLoaded = false
        isDemo = false
    }

    #if DEBUG
    func loadDemo() {
        let sample = DemoData.make()
        items = sample.items
        folders = sample.folders
        isDemo = true
        isLoaded = true
        storageMode = .demo
    }
    #endif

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
            if !isDemo { try await keychain.save(data, id: item.id, record: .item) }
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index] = item
            } else {
                items.append(item)
            }
            await refreshStorageMode()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func delete(_ item: VaultItem) async {
        do {
            if !isDemo { try await keychain.delete(id: item.id, record: .item) }
            items.removeAll { $0.id == item.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleFavorite(_ item: VaultItem) async {
        var item = item
        item.isFavorite.toggle()
        await save(item)
    }

    var tagCounts: [(tag: String, count: Int)] {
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

    func folder(id: Folder.ID?) -> Folder? {
        guard let id else { return nil }
        return folders.first { $0.id == id }
    }
}

nonisolated enum VaultCoding {
    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        return decoder
    }
}
