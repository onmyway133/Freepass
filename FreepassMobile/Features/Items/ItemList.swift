//
//  ItemList.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct ItemList: View {
    let nav: MobileNavigation
    let items: [VaultItem]
    @Environment(VaultStore.self) private var store
    @Environment(ClipboardService.self) private var clipboard

    var body: some View {
        List {
            ForEach(ItemSection.sections(of: items)) { section in
                Section(section.title) {
                    ForEach(section.items) { item in
                        row(item)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
    }

    private func row(_ item: VaultItem) -> some View {
        Button {
            nav.open(item.id)
        } label: {
            MobileItemRow(
                item: item,
                vault: nav.vm.vaultID == nil && store.vaults.count > 1 ? store.vault(id: item.vaultID) : nil,
                isSelected: nav.isSplit && nav.vm.selectedItemID == item.id
            )
        }
        .buttonStyle(.plain)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .swipeActions(edge: .leading) {
            Button(item.isFavorite ? "Unfavorite" : "Favorite", systemImage: item.isFavorite ? "star.slash" : "star") {
                Task { await store.toggleFavorite(item) }
            }
            .tint(.yellow)
        }
        .swipeActions(edge: .trailing) {
            Button("Delete", systemImage: "trash") { nav.vm.requestDelete(item) }
                .tint(.red)
            if let secret = item.primarySecret {
                Button("Copy", systemImage: "document.on.document") {
                    clipboard.copy(secret.value, label: item.label(for: secret.key), kind: .secret)
                }
                .tint(.blue)
            }
        }
        .contextMenu { MobileItemMenu(item: item, nav: nav) }
    }
}
