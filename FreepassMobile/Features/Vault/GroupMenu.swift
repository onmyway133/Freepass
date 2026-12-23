//
//  GroupMenu.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct GroupMenu: View {
    let selection: MainViewModel.SidebarSelection
    let nav: MobileNavigation
    @Environment(VaultStore.self) private var store

    var body: some View {
        switch selection {
        case .folder(let id):
            if let folder = store.folder(id: id) {
                Button("Edit Folder", systemImage: "pencil") { nav.vm.groupEditor = .folder(folder) }
                Button("Delete Folder", systemImage: "trash", role: .destructive) {
                    nav.close(selection)
                    Task { await store.deleteFolder(folder) }
                }
            }
        case .tag(let tag):
            Button("Edit Tag", systemImage: "pencil") { nav.vm.groupEditor = .tag(tag) }
            Button("Delete Tag", systemImage: "trash", role: .destructive) {
                nav.close(selection)
                Task { await store.deleteTag(tag) }
            }
        default:
            EmptyView()
        }
    }
}
