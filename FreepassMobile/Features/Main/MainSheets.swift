//
//  MainSheets.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct MainSheets: ViewModifier {
    @Bindable var nav: MobileNavigation
    @Bindable var inbox: SharedItemInbox
    @Environment(VaultStore.self) private var store

    func body(content: Content) -> some View {
        @Bindable var vm = nav.vm
        content
            .sheet(item: $nav.sheet) { sheet in
                switch sheet {
                case .newItem:
                    NewItemSheet(nav: nav)
                case .vault(let vault, let isNew):
                    VaultForm(vault: vault, isNew: isNew) { vm.vaultID = $0.id }
                }
            }
            .sheet(item: $vm.editor) { request in
                NavigationStack {
                    ItemForm(item: request.item, isNew: request.isNew) { saved in
                        if request.isNew { nav.open(saved.id) }
                    }
                }
            }
            .sheet(item: $vm.groupEditor) { GroupForm(request: $0, nav: nav) }
            .sheet(item: $vm.sharing) { ShareItemForm(item: $0) }
            .sheet(item: $vm.history) { HistoryScreen(itemID: $0.id) }
            .sheet(item: $inbox.pending) { file in
                OpenSharedItemForm(file: file) { item in
                    var item = item
                    item.vaultID = vm.vaultID == Vault.defaultID ? nil : vm.vaultID
                    vm.editor = .init(item: item, isNew: true)
                }
            }
            .sheet(item: $vm.importer) { ImportForm(model: $0) }
            .sheet(item: $vm.exporter) { ExportForm(model: $0) }
            .sheet(item: $vm.restorer) { RestoreForm(model: $0) }
            .alert(
                "Delete “\(vm.pendingDelete?.title ?? "")”?",
                isPresented: Binding(get: { vm.pendingDelete != nil }, set: { if !$0 { vm.pendingDelete = nil } }),
                presenting: vm.pendingDelete
            ) { item in
                Button("Delete", role: .destructive) {
                    nav.close(item.id)
                    Task { await store.delete(item) }
                }
            } message: { item in
                Text((store.storageMode == .iCloud
                      ? "This removes it from iCloud Keychain on all your devices."
                      : "This removes it from this device.") + store.passkeyWarning(for: item))
            }
    }
}
