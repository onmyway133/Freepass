//
//  ItemListView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ItemListView: View {
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        let items = vm.visibleItems(in: store)
        List(items, selection: $vm.selectedItemID) { item in
            ItemRow(item: item, folderName: store.folder(id: item.folderID)?.name)
                .tag(item.id)
                .contextMenu { contextMenu(for: item) }
        }
        .overlay { emptyState(isEmpty: items.isEmpty) }
        .navigationTitle(vm.title(in: store))
        .toolbar { toolbarContent }
        .onDeleteCommand { deleteSelected() }
    }

    @ViewBuilder
    private func emptyState(isEmpty: Bool) -> some View {
        if isEmpty {
            if vm.searchText.isEmpty {
                ContentUnavailableView(
                    "Nothing Here Yet",
                    systemSymbol: .trayFill,
                    description: Text("Add a login, card, note, or API credential with the + button.")
                )
            } else {
                ContentUnavailableView.search(text: vm.searchText)
            }
        }
    }

    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                ForEach(VaultItem.Kind.allCases) { kind in
                    Button {
                        vm.startNew(kind: kind)
                    } label: {
                        Label(kind.title, systemSymbol: kind.symbol)
                    }
                }
            } label: {
                Label("New Item", systemSymbol: .plus)
            } primaryAction: {
                vm.startNew(kind: defaultNewKind)
            }
            .help("New Item")
        }
    }

    private var defaultNewKind: VaultItem.Kind {
        if case .kind(let kind) = vm.sidebar { return kind }
        return .login
    }

    @ViewBuilder
    private func contextMenu(for item: VaultItem) -> some View {
        if let secret = item.primarySecret, let spec = item.kind.fieldSpecs.first(where: { $0.key == secret.key }) {
            Button("Copy \(spec.label)") {
                clipboard.copy(secret.value, label: spec.label, kind: .secret)
            }
        }
        if item.kind == .login, !item[.username].isEmpty {
            Button("Copy Username") {
                clipboard.copy(item[.username], label: "Username", kind: .plain)
            }
        }
        Divider()
        Button(item.isFavorite ? "Remove from Favorites" : "Add to Favorites") {
            Task { await store.toggleFavorite(item) }
        }
        Button("Edit…") { vm.startEdit(item) }
        Divider()
        Button("Delete", role: .destructive) {
            Task { await store.delete(item) }
        }
    }

    private func deleteSelected() {
        guard let id = vm.selectedItemID, let item = store.item(id: id) else { return }
        vm.selectedItemID = nil
        Task { await store.delete(item) }
    }
}
