//
//  MainView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct MainView: View {
    @Environment(VaultStore.self) private var store
    @State private var vm = MainViewModel()
    @Environment(ReminderService.self) private var reminders
    @State private var inbox = SharedItemInbox.shared

    var body: some View {
        NavigationSplitView {
            HStack(spacing: 0) {
                VaultRail(vm: vm)
                SidebarView(vm: vm)
            }
            .navigationSplitViewColumnWidth(min: 270, ideal: 300, max: 370)
        } content: {
            ItemListView(vm: vm)
                .navigationSplitViewColumnWidth(min: 260, ideal: 320, max: 420)
        } detail: {
            detail
                .background { WindowBackdrop() }
        }
        .searchable(text: $vm.searchText, placement: .toolbar, prompt: "Search")
        .sheet(item: $vm.editor) { request in
            ItemEditorView(item: request.item, isNew: request.isNew) { saved in
                vm.selectedItemID = saved.id
            }
        }
        .sheet(item: $vm.sharing) { item in
            ShareItemSheet(item: item)
        }
        .sheet(item: $vm.history) { item in
            HistorySheet(itemID: item.id)
        }
        .sheet(item: $inbox.pending) { file in
            OpenSharedItemSheet(file: file) { item in
                var item = item
                item.vaultID = vm.vaultID == Vault.defaultID ? nil : vm.vaultID
                vm.editor = .init(item: item, isNew: true)
            }
        }
        .sheet(item: $vm.importer) { model in
            ImportSheet(model: model)
        }
        .sheet(item: $vm.exporter) { model in
            ExportSheet(model: model)
        }
        .sheet(item: $vm.restorer) { model in
            RestoreSheet(model: model)
        }
        .onChange(of: inbox.pendingBackup?.id, initial: true) { openBackup() }
        .overlay(alignment: .bottom) { CopyToast() }
        .sheet(item: $vm.groupEditor) { GroupEditorView(request: $0, vm: vm) }

        .confirmationDialog(
            "Delete “\(vm.pendingDelete?.title ?? "")”?",
            isPresented: deleteBinding,
            presenting: vm.pendingDelete
        ) { item in
            Button("Delete", role: .destructive) {
                if vm.selectedItemID == item.id { vm.selectedItemID = nil }
                Task { await store.delete(item) }
            }
        } message: { item in
            Text((store.storageMode == .iCloud
                  ? "This removes it from iCloud Keychain on all your devices."
                  : "This removes it from this Mac's keychain.") + store.passkeyWarning(for: item))
        }
        .focusedSceneValue(\.mainViewModel, vm)
        .onChange(of: reminders.pendingItemID, initial: true) { _, id in
            openReminder(id)
        }
        #if DEBUG
        .task { SnapshotDriver.run(vm: vm) }
        #endif
    }

    private func openBackup() {
        guard let file = inbox.pendingBackup else { return }
        inbox.pendingBackup = nil
        if store.isDemo {
            store.errorMessage = "Leave Sandbox mode to restore a backup."
        } else {
            vm.startRestore(file)
        }
    }

    private func openReminder(_ id: VaultItem.ID?) {
        guard let id, let item = store.item(id: id) else { return }
        reminders.pendingItemID = nil
        vm.vaultID = item.resolvedVaultID
        vm.sidebar = .all
        vm.selectedItemID = id
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { vm.pendingDelete != nil }, set: { if !$0 { vm.pendingDelete = nil } })
    }

    @ViewBuilder
    private var detail: some View {
        if let id = vm.selectedItemID, let item = store.item(id: id) {
            ItemDetailView(item: item, vm: vm)
                .id(item.id)
        } else {
            NoSelectionView(vaultID: vm.vaultID)
        }
    }
}

extension FocusedValues {
    @Entry var mainViewModel: MainViewModel?
}
