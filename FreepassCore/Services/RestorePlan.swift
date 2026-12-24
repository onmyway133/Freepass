//
//  RestorePlan.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct RestorePlan: Sendable {
    private(set) var vaults: [Vault] = []
    private(set) var folders: [Folder] = []
    private(set) var tags: [Tag] = []
    private(set) var items: [VaultItem] = []
    private(set) var passkeys: [Passkey] = []
    private(set) var identical = 0
    private(set) var kept = 0

    var isEmpty: Bool {
        vaults.isEmpty && folders.isEmpty && tags.isEmpty && items.isEmpty && passkeys.isEmpty
    }

    init(_ backup: VaultBackup, into current: VaultBackup) {
        var vaultIDs = Set(current.vaults.map(\.id)).union([Vault.defaultID])
        let canReplacePersonal = current.vaults.allSatisfy { !$0.isDefault || $0 == .personal }
        for vault in backup.vaults {
            if vault.isDefault {
                if canReplacePersonal, vault != .personal, !vaults.contains(where: \.isDefault) { vaults.append(vault) }
            } else if vaultIDs.insert(vault.id).inserted {
                vaults.append(vault)
            }
        }

        func knownVault(_ id: Vault.ID?) -> Vault.ID? {
            guard let id, id != Vault.defaultID, vaultIDs.contains(id) else { return nil }
            return id
        }

        var folderIDs = Dictionary(current.folders.map { ($0.id, $0.id) }, uniquingKeysWith: { first, _ in first })
        for var folder in backup.folders where folderIDs[folder.id] == nil {
            folder.vaultID = knownVault(folder.vaultID)
            let match = current.folders.first {
                $0.resolvedVaultID == folder.resolvedVaultID
                    && $0.name.caseInsensitiveCompare(folder.name) == .orderedSame
            }
            folderIDs[folder.id] = match?.id ?? folder.id
            if match == nil { folders.append(folder) }
        }

        var tagNames = Set(current.tags.map { $0.name.lowercased() })
        for tag in backup.tags where tagNames.insert(tag.name.lowercased()).inserted {
            tags.append(tag)
        }

        let existing = Dictionary(current.items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var added = Set<VaultItem.ID>()
        for var item in backup.items {
            item.vaultID = knownVault(item.vaultID)
            item.folderID = item.folderID.flatMap { folderIDs[$0] }
            if let match = existing[item.id] {
                if Self.comparable(match) == Self.comparable(item) { identical += 1 } else { kept += 1 }
            } else if added.insert(item.id).inserted {
                items.append(item)
            }
        }

        var passkeyIDs = Set((current.passkeys ?? []).map(\.id))
        for passkey in backup.passkeys ?? [] where existing[passkey.itemID] != nil || added.contains(passkey.itemID) {
            if passkeyIDs.insert(passkey.id).inserted { passkeys.append(passkey) }
        }
    }

    private static func comparable(_ item: VaultItem) -> VaultItem {
        var item = item
        item.vaultID = item.resolvedVaultID
        item.tags = item.tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        item.createdAt = .distantPast
        item.updatedAt = .distantPast
        return item
    }
}
