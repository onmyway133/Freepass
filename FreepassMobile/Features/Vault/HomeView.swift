//
//  HomeView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct HomeView: View {
    @Bindable var nav: MobileNavigation
    @Environment(VaultStore.self) private var store
    @Environment(LockService.self) private var lock

    var body: some View {
        let library = LibraryContents(vm: nav.vm, store: store)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SandboxBanner()
                if library.main[0].count == 0 {
                    EmptyVaultView(nav: nav)
                } else {
                    tiles(library.main)
                    section("Categories") { tiles(library.kinds) }
                }
                if !library.folders.isEmpty {
                    section("Folders") { rows(library.folders) }
                }
                if !library.tags.isEmpty {
                    section("Tags") { rows(library.tags) }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(nav.vm.vaultID.flatMap { store.vault(id: $0)?.name } ?? "All Vaults")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { VaultSwitcher(nav: nav) }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Lock", systemImage: "lock") { lock.lock() }
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Item", systemImage: "plus") { nav.sheet = .newItem }
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func tiles(_ entries: [LibraryContents.Entry]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            ForEach(entries) { entry in
                NavigationLink(value: MobileNavigation.Route.list(entry.selection)) {
                    LibraryTile(entry: entry)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func rows(_ entries: [LibraryContents.Entry]) -> some View {
        VStack(spacing: 8) {
            ForEach(entries) { entry in
                NavigationLink(value: MobileNavigation.Route.list(entry.selection)) {
                    LibraryRow(entry: entry)
                }
                .buttonStyle(.plain)
                .contextMenu { GroupMenu(selection: entry.selection, nav: nav) }
            }
        }
    }
}
