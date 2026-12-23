//
//  MobileNavigation.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Observation

@Observable
final class MobileNavigation {
    enum Section: Hashable {
        case vault
        case codes
        case generator
        case settings
        case search
    }

    enum Route: Hashable {
        case list(MainViewModel.SidebarSelection)
        case item(VaultItem.ID)
    }

    enum Sheet: Identifiable {
        case newItem
        case vault(Vault, isNew: Bool)

        var id: String {
            switch self {
            case .newItem: "new"
            case .vault(let vault, _): vault.id.uuidString
            }
        }
    }

    let vm = MainViewModel()
    var section: Section = .vault
    var sheet: Sheet?
    private(set) var isSplit = false
    var paths: [Section: [Route]] = [:] {
        didSet { syncSelection() }
    }

    func open(_ id: VaultItem.ID) {
        if isSplit {
            vm.selectedItemID = id
        } else if paths[section]?.last != .item(id) {
            paths[section, default: []].append(.item(id))
        }
    }

    func reveal(_ item: VaultItem) {
        if vm.vaultID != nil { vm.vaultID = item.resolvedVaultID }
        section = .vault
        if isSplit {
            vm.sidebar = .all
            vm.selectedItemID = item.id
        } else {
            paths[.vault] = [.item(item.id)]
        }
    }

    func close(_ id: VaultItem.ID) {
        if vm.selectedItemID == id { vm.selectedItemID = nil }
        paths = paths.mapValues { $0.filter { $0 != .item(id) } }
    }

    func show(_ selection: MainViewModel.SidebarSelection) {
        if isSplit {
            section = .vault
            vm.sidebar = selection
        } else {
            paths[.vault, default: []].append(.list(selection))
        }
    }

    func close(_ selection: MainViewModel.SidebarSelection) {
        if vm.sidebar == selection { vm.sidebar = .all }
        paths = paths.mapValues { $0.filter { $0 != .list(selection) } }
    }

    func rename(_ old: MainViewModel.SidebarSelection, to new: MainViewModel.SidebarSelection) {
        if vm.sidebar == old { vm.sidebar = new }
        paths = paths.mapValues { $0.map { $0 == .list(old) ? .list(new) : $0 } }
    }

    func adapt(isSplit: Bool) {
        guard isSplit != self.isSplit else { return }
        if isSplit {
            if case .item(let id) = paths[section]?.last { vm.selectedItemID = id }
            self.isSplit = true
            if section == .search { section = .vault }
        } else {
            let selection = vm.sidebar ?? .all
            let item = vm.selectedItemID
            self.isSplit = false
            var path: [Route] = section == .vault ? [.list(selection)] : []
            if let item { path.append(.item(item)) }
            paths = [section: path]
        }
    }

    private func syncSelection() {
        guard !isSplit else { return }
        let lists = (paths[.vault] ?? []).compactMap { route in
            if case .list(let selection) = route { selection } else { nil }
        }
        vm.sidebar = lists.last ?? .all
    }
}
