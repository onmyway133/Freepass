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
    var searchText = ""
    var selectedItemID: VaultItem.ID?
    var editor: EditorRequest?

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
        store.items
            .filter { matchesSidebar($0, now: now) }
            .filter { $0.matches(query: searchText) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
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
}
