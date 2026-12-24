//
//  ItemContextMenu.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemContextMenu: View {
    let item: VaultItem
    let vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        if let secret = item.primarySecret {
            let label = item.kind.fieldSpecs.first { $0.key == secret.key }?.label ?? "Secret"
            Button("Copy \(label)", systemSymbol: .key) {
                clipboard.copy(secret.value, label: label, kind: .secret)
            }
        }
        if item.kind == .login, !item[.username].isEmpty {
            Button("Copy Username", systemSymbol: .person) {
                clipboard.copy(item[.username], label: "Username", kind: .plain)
            }
        }
        if let url = item.websiteURL {
            Button("Open Website", systemSymbol: .safari) { NSWorkspace.shared.open(url) }
        }
        Divider()
        Button(item.isFavorite ? "Remove from Favorites" : "Add to Favorites",
               systemSymbol: item.isFavorite ? .starSlash : .star) {
            Task { await store.toggleFavorite(item) }
        }
        Menu {
            Button("None") { move(to: nil) }
            Divider()
            ForEach(store.folders(in: item.resolvedVaultID)) { folder in
                Button(folder.name) { move(to: folder.id) }
            }
        } label: {
            Label("Move to Folder", systemSymbol: .folder)
        }
        if store.vaults.count > 1 {
            Menu {
                ForEach(store.vaults) { vault in
                    Button(vault.name) { Task { await store.move(item, to: vault.id) } }
                        .disabled(vault.id == item.resolvedVaultID)
                }
            } label: {
                Label("Move to Vault", systemSymbol: .archivebox)
            }
        }
        Button("Send Encrypted Copy…", systemSymbol: .squareAndArrowUp) {
            vm.sharing = item
        }
        Button("Duplicate", systemSymbol: .plusSquareOnSquare) {
            var copy = item
            copy.id = UUID()
            copy.title += " copy"
            copy.createdAt = .now
            Task { await store.save(copy) }
        }
        Button("Edit…", systemSymbol: .pencil) { vm.startEdit(item) }
        Button("History…", systemSymbol: .clockArrowTriangleheadCounterclockwiseRotate90) { vm.history = item }
        Divider()
        Button("Delete…", systemSymbol: .trash, role: .destructive) {
            vm.requestDelete(item)
        }
    }

    private func move(to folderID: Folder.ID?) {
        var moved = item
        moved.folderID = folderID
        Task { await store.save(moved) }
    }
}

extension Button where Label == SwiftUI.Label<Text, Image> {
    init(_ title: String, systemSymbol: SFSymbol, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.init(role: role, action: action) {
            SwiftUI.Label(title, systemSymbol: systemSymbol)
        }
    }
}
