//
//  ImportBatch.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct ImportBatch: Sendable {
    var source: String
    var items: [VaultItem] = []
    var folders: [Folder] = []
    var skippedPasskeys = 0
    var skippedAttachments = 0

    mutating func folderID(named name: String) -> Folder.ID? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        if let folder = folders.first(where: { $0.name == name }) { return folder.id }
        let folder = Folder(name: name)
        folders.append(folder)
        return folder.id
    }
}

nonisolated struct ImportPlan: Sendable {
    var items: [VaultItem] = []
    var folders: [Folder] = []
    var duplicates = 0

    init(items: [VaultItem], folders: [Folder]) {
        self.items = items
        self.folders = folders
    }

    init(_ batch: ImportBatch, into vaultID: Vault.ID, items existing: [VaultItem], folders existingFolders: [Folder]) {
        let storedVaultID = vaultID == Vault.defaultID ? nil : vaultID
        let known = Set(existing.filter { $0.resolvedVaultID == vaultID }.map(Fingerprint.init))
        let vaultFolders = existingFolders.filter { $0.resolvedVaultID == vaultID }
        let batchFolders = Dictionary(batch.folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        for var item in batch.items {
            guard !known.contains(Fingerprint(item)) else {
                duplicates += 1
                continue
            }
            item.vaultID = storedVaultID
            if let id = item.folderID, var folder = batchFolders[id] {
                if let match = vaultFolders.first(where: { $0.name.caseInsensitiveCompare(folder.name) == .orderedSame }) {
                    item.folderID = match.id
                } else if !folders.contains(where: { $0.id == id }) {
                    folder.vaultID = storedVaultID
                    folders.append(folder)
                }
            }
            items.append(item)
        }
    }

    private struct Fingerprint: Hashable {
        let kind: VaultItem.Kind
        let title: String
        let fields: [String: String]
        let customFields: [[String]]
        let notes: String

        init(_ item: VaultItem) {
            kind = item.kind
            title = item.title
            fields = item.fields
            customFields = item.customFields.map { [$0.label, $0.value] }
            notes = item.notes
        }
    }
}

nonisolated extension VaultItem {
    mutating func importValue(_ value: String, for key: Field.Key?, label: String, isSecret: Bool) {
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if let key, let spec = kind.fieldSpecs.first(where: { $0.key == key }), self[key].isEmpty,
           spec.style != .oneTimeCode || OneTimePassword(value) != nil {
            self[key] = value
            return
        }
        let label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        customFields.append(CustomField(label: label.isEmpty ? "Field" : label, value: value, isSecret: isSecret))
    }

    mutating func importWebsites(_ urls: [String]) {
        var seen = Set<String>()
        let urls = urls
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
        let main = urls.first { !$0.contains("://") || $0.lowercased().hasPrefix("http") }
        if let main { importValue(main, for: .website, label: "Website", isSecret: false) }
        for url in urls where url != main {
            importValue(url, for: nil, label: "Website", isSecret: false)
        }
    }

    mutating func importExpiry(day: String) -> Bool {
        guard expiresAt == nil,
              let start = Self.fieldDateFormatter().date(from: String(day.prefix(10))),
              let next = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return false }
        expiresAt = next.addingTimeInterval(-1)
        return true
    }

    mutating func fillMissingTitle() {
        title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard title.isEmpty else { return }
        title = websiteURL?.host() ?? (self[.username].isEmpty ? kind.title : self[.username])
    }
}
