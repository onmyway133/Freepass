//
//  VaultRail.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct VaultRail: View {
    @Bindable var vm: MainViewModel
    @Environment(VaultStore.self) private var store
    @Environment(LockService.self) private var lock
    @Environment(\.openSettings) private var openSettings
    @State private var editing: VaultEditorView.Request?
    @State private var pendingDelete: Vault?

    static let width: CGFloat = 68

    var body: some View {
        VStack(spacing: 10) {
            ScrollView {
                VStack(spacing: 10) {
                    allVaultsTile
                    Divider().frame(width: 28)
                    ForEach(store.vaults) { vault in
                        tile(for: vault)
                    }
                    addButton
                }
                .padding(.vertical, 6)
            }
            .scrollIndicators(.never)
            Spacer(minLength: 0)
            bottomButtons
        }
        .padding(.top, 48)
        .padding(.bottom, 12)
        .frame(width: Self.width)
        .frame(maxHeight: .infinity)
        .background(RailBackground())
        .sheet(item: $editing) { request in
            VaultEditorView(request: request) { saved in vm.vaultID = saved.id }
        }
        .confirmationDialog(
            "Delete the vault “\(pendingDelete?.name ?? "")”?",
            isPresented: deleteBinding,
            presenting: pendingDelete
        ) { vault in
            Button("Delete Vault", role: .destructive) {
                if vm.vaultID == vault.id { vm.vaultID = Vault.defaultID }
                Task { await store.deleteVault(vault) }
            }
        } message: { _ in
            Text("Its items and folders move to \(store.vault(id: Vault.defaultID)?.name ?? "Personal"). Nothing is deleted.")
        }
    }

    private var allVaultsTile: some View {
        RailTile(
            symbol: .squareStack3dUpFill,
            color: .gray,
            title: "All Vaults",
            badge: attentionCount(in: nil),
            isSelected: vm.vaultID == nil
        ) {
            vm.vaultID = nil
        }
    }

    private func tile(for vault: Vault) -> some View {
        RailTile(
            symbol: vault.icon.symbol,
            color: vault.tint.color,
            title: vault.name,
            badge: attentionCount(in: vault.id),
            isSelected: vm.vaultID == vault.id
        ) {
            vm.vaultID = vault.id
        }
        .contextMenu {
            Button("Edit Vault…") { editing = .init(vault: vault, isNew: false) }
            if !vault.isDefault {
                Divider()
                Button("Delete Vault…", role: .destructive) { pendingDelete = vault }
            }
        }
        .dropDestination(for: ItemDragPayload.self) { payloads, _ in
            let items = payloads.compactMap { store.item(id: $0.id) }
            guard !items.isEmpty else { return false }
            Task {
                for item in items { await store.move(item, to: vault.id) }
            }
            return true
        }
    }

    private var addButton: some View {
        Button {
            editing = .init(vault: Vault(name: "", icon: .briefcase, tint: nextTint), isNew: true)
        } label: {
            Image(systemSymbol: .plus)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 40, height: 40)
                .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 12, style: .continuous))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help("New Vault")
        .accessibilityLabel("New Vault")
    }

    private var bottomButtons: some View {
        VStack(spacing: 6) {
            railButton(.lockFill, "Lock (⌃⌘L)") { lock.lock() }
            railButton(.gearshape, "Settings (⌘,)") { openSettings() }
        }
    }

    private func railButton(_ symbol: SFSymbol, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemSymbol: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 34, height: 34)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
    }

    private func attentionCount(in vaultID: Vault.ID?) -> Int {
        let now = Date.now
        return store.items(in: vaultID).filter {
            switch $0.expiryBucket(now: now) {
            case .expired, .soon: true
            case .later, nil: false
            }
        }.count
    }

    private var nextTint: Vault.Tint {
        let used = Set(store.vaults.map(\.tint))
        return Vault.Tint.allCases.first { !used.contains($0) } ?? .blue
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }
}

struct RailTile: View {
    let symbol: SFSymbol
    let color: Color
    let title: String
    let badge: Int
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemSymbol: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(color.gradient, in: .rect(cornerRadius: isSelected ? 13 : 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: isSelected ? 13 : 20, style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 1)
                }
                .shadow(color: color.opacity(isSelected ? 0.4 : 0), radius: 6, y: 2)
                .scaleEffect(isHovered && !isSelected ? 1.06 : 1)
                .overlay(alignment: .topTrailing) { badgeView }
                .frame(width: VaultRail.width, height: 44)
                .overlay(alignment: .leading) { selectionBar }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.snappy(duration: 0.22), value: isSelected)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .help(title)
        .accessibilityLabel(badge > 0 ? "\(title), \(badge) need attention" : title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var badgeView: some View {
        if badge > 0 {
            Text(badge > 99 ? "99+" : "\(badge)")
                .font(.system(size: 10, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .frame(minWidth: 18, minHeight: 18)
                .background(.red, in: .capsule)
                .overlay(Capsule().strokeBorder(Color(nsColor: .windowBackgroundColor), lineWidth: 2))
                .offset(x: -6, y: -4)
        }
    }

    private var selectionBar: some View {
        Capsule()
            .fill(.primary)
            .frame(width: 4, height: isSelected ? 28 : (isHovered ? 10 : 0))
            .offset(x: -1)
            .opacity(isSelected || isHovered ? 1 : 0)
    }
}

private struct RailBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Rectangle()
            .fill(colorScheme == .dark ? Color.black.opacity(0.28) : Color.black.opacity(0.045))
            .overlay(alignment: .trailing) {
                Rectangle().fill(.separator).frame(width: 1)
            }
            .ignoresSafeArea()
    }
}
