//
//  VaultSwitcher.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct VaultSwitcher: View {
    @Bindable var nav: MobileNavigation
    @Environment(VaultStore.self) private var store
    @State private var isPresented = false
    @State private var pendingDelete: Vault?

    var body: some View {
        Button {
            isPresented = true
        } label: {
            HStack(spacing: 6) {
                FluentEmoji(current?.icon.emoji ?? "card_index_dividers", size: 24)
                if nav.isSplit {
                    Text(current?.name ?? "All Vaults")
                        .fontWeight(.semibold)
                        .lineLimit(1)
                }
                Image(systemSymbol: .chevronUpChevronDown)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityLabel("Vault: \(current?.name ?? "All Vaults")")
        .popover(isPresented: $isPresented) {
            list
                .presentationCompactAdaptation(.popover)
        }
        .alert(
            "Delete the vault “\(pendingDelete?.name ?? "")”?",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            presenting: pendingDelete
        ) { vault in
            Button("Delete Vault", role: .destructive) {
                if nav.vm.vaultID == vault.id { nav.vm.vaultID = Vault.defaultID }
                Task { await store.deleteVault(vault) }
            }
        } message: { _ in
            Text("Its items and folders move to \(store.vault(id: Vault.defaultID)?.name ?? "Personal"). Nothing is deleted.")
        }
    }

    private var current: Vault? {
        nav.vm.vaultID.flatMap { store.vault(id: $0) }
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: 4) {
                OptionRow(
                    title: "All Vaults", subtitle: ImportText.items(store.items.count), emoji: "card_index_dividers",
                    isSelected: nav.vm.vaultID == nil
                ) {
                    choose(nil)
                }
                ForEach(store.vaults) { vault in
                    OptionRow(
                        title: vault.name, subtitle: ImportText.items(store.items(in: vault.id).count),
                        emoji: vault.icon.emoji, isSelected: nav.vm.vaultID == vault.id
                    ) {
                        choose(vault.id)
                    }
                    .contextMenu {
                        Button("Edit Vault", systemImage: "pencil") { edit(vault, isNew: false) }
                        if !vault.isDefault {
                            Button("Delete Vault", systemImage: "trash", role: .destructive) {
                                isPresented = false
                                pendingDelete = vault
                            }
                        }
                    }
                }
                HStack(spacing: 8) {
                    if let current {
                        Button("Edit") { edit(current, isNew: false) }
                    }
                    Button("New Vault") {
                        edit(Vault(name: "", icon: .briefcase, tint: nextTint), isNew: true)
                    }
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .padding(.top, 8)
            }
            .padding(12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(minWidth: 280, maxHeight: 480)
    }

    private var nextTint: Vault.Tint {
        let used = Set(store.vaults.map(\.tint))
        return Vault.Tint.allCases.first { !used.contains($0) } ?? .blue
    }

    private func choose(_ id: Vault.ID?) {
        nav.vm.vaultID = id
        isPresented = false
    }

    private func edit(_ vault: Vault, isNew: Bool) {
        isPresented = false
        nav.sheet = .vault(vault, isNew: isNew)
    }
}
