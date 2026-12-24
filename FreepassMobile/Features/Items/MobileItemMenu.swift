//
//  MobileItemMenu.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MobileItemMenu: View {
    let item: VaultItem
    let nav: MobileNavigation
    @Environment(VaultStore.self) private var store
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        if let secret = item.primarySecret {
            let label = item.label(for: secret.key)
            Button("Copy \(label)", systemImage: "key") {
                clipboard.copy(secret.value, label: label, kind: .secret)
            }
        }
        if item.kind == .login, !item[.username].isEmpty {
            Button("Copy Username", systemImage: "person") {
                clipboard.copy(item[.username], label: "Username", kind: .plain)
            }
        }
        if let url = item.websiteURL {
            Link(destination: url) { Label("Open Website", systemImage: "safari") }
        }
        Divider()
        Menu("Move to Folder", systemImage: "folder") {
            Button("None") { move(to: nil) }
            ForEach(store.folders(in: item.resolvedVaultID)) { folder in
                Button(folder.name) { move(to: folder.id) }
            }
        }
        if store.vaults.count > 1 {
            Menu("Move to Vault", systemImage: "archivebox") {
                ForEach(store.vaults) { vault in
                    Button(vault.name) {
                        Task { await store.move(item, to: vault.id) }
                    }
                    .disabled(vault.id == item.resolvedVaultID)
                }
            }
        }
        Button("Send Encrypted Copy", systemImage: "square.and.arrow.up") { nav.vm.sharing = item }
        Button("Duplicate", systemImage: "plus.square.on.square") { duplicate() }
        Button("Edit", systemImage: "pencil") { nav.vm.startEdit(item) }
        Button("History", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90") { nav.vm.history = item }
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive) { nav.vm.requestDelete(item) }
    }

    private func move(to folderID: Folder.ID?) {
        var moved = item
        moved.folderID = folderID
        Task { await store.save(moved) }
    }

    private func duplicate() {
        var copy = item
        copy.id = UUID()
        copy.title += " copy"
        copy.createdAt = .now
        Task { await store.save(copy) }
    }
}

extension VaultItem {
    func label(for key: Field.Key) -> String {
        kind.fieldSpecs.first { $0.key == key }?.label ?? "Secret"
    }
}
