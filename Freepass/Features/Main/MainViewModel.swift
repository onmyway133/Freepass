//
//  MainViewModel.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation

@Observable
final class MainViewModel {
    var sidebar: SidebarSelection? = .all
    var vaultID: Vault.ID? = Vault.defaultID {
        didSet {
            guard vaultID != oldValue else { return }
            selectedItemID = nil
            if case .folder = sidebar { sidebar = .all }
        }
    }
    var searchText = ""
    var selectedItemID: VaultItem.ID?
    var editor: EditorRequest?
    var pendingDelete: VaultItem?

    enum SidebarSelection: Hashable {
        case all
        case favorites
        case expiring
        case agentAccess
        case kind(VaultItem.Kind)
        case folder(Folder.ID)
        case tag(String)
    }

    struct EditorRequest: Identifiable {
        let id = UUID()
        let item: VaultItem
        let isNew: Bool
    }

    func visibleItems(in store: VaultStore, now: Date = .now) -> [VaultItem] {
        store.items(in: vaultID)
            .filter { matchesSidebar($0, now: now) }
            .filter { $0.matches(query: searchText) }
    }

    func moveSelection(by offset: Int, in ordered: [VaultItem]) {
        guard !ordered.isEmpty else { return }
        guard let id = selectedItemID, let index = ordered.firstIndex(where: { $0.id == id }) else {
            selectedItemID = (offset > 0 ? ordered.first : ordered.last)?.id
            return
        }
        let next = min(max(index + offset, 0), ordered.count - 1)
        selectedItemID = ordered[next].id
    }

    func title(in store: VaultStore) -> String {
        switch sidebar ?? .all {
        case .all: "All Items"
        case .favorites: "Favorites"
        case .expiring: "Expiring"
        case .agentAccess: "Agent Access"
        case .kind(let kind): kind.pluralTitle
        case .folder(let id): store.folder(id: id)?.name ?? "Folder"
        case .tag(let tag): "#\(tag)"
        }
    }

    private func matchesSidebar(_ item: VaultItem, now: Date) -> Bool {
        switch sidebar ?? .all {
        case .all: true
        case .favorites: item.isFavorite
        case .expiring:
            switch item.expiryStatus(now: now) {
            case .expired, .expiringSoon: true
            case .none, .valid: false
            }
        case .agentAccess: item.allowsAgentAccess
        case .kind(let kind): item.kind == kind
        case .folder(let id): item.folderID == id
        case .tag(let tag): item.tags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame }
        }
    }

    func newItem(kind: VaultItem.Kind) -> VaultItem {
        var item = VaultItem(kind: kind)
        if let vaultID, vaultID != Vault.defaultID { item.vaultID = vaultID }
        switch sidebar {
        case .folder(let id): item.folderID = id
        case .tag(let tag): item.tags = [tag]
        case .favorites: item.isFavorite = true
        case .agentAccess: item.allowsAgentAccess = true
        default: break
        }
        return item
    }

    func startNew(kind: VaultItem.Kind) {
        editor = EditorRequest(item: newItem(kind: kind), isNew: true)
    }

    func startEdit(_ item: VaultItem) {
        editor = EditorRequest(item: item, isNew: false)
    }

    func requestDelete(_ item: VaultItem) {
        pendingDelete = item
    }

    var defaultNewKind: VaultItem.Kind {
        if case .kind(let kind) = sidebar { return kind }
        if sidebar == .agentAccess { return .apiCredential }
        return .login
    }
}
