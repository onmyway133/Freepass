//
//  HistoryScreen.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct HistoryScreen: View {
    let itemID: VaultItem.ID
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [VaultStore.HistoryEntry]?
    @State private var confirmsClear = false

    private var item: VaultItem? { store.item(id: itemID) }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("History")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                .navigationDestination(for: ItemRevision.self) { revision in
                    if let item {
                        RevisionScreen(revision: revision, current: item) { dismiss() }
                    }
                }
        }
        .overlay(alignment: .top) { CopyToast() }
        .task(id: item) { await load() }
    }

    @ViewBuilder
    private var content: some View {
        if let entries, !entries.isEmpty {
            Form {
                Section {
                    ForEach(entries) { entry in
                        NavigationLink(value: entry.revision) {
                            InfoRow(
                                emoji: "counterclockwise_arrows_button", color: .teal,
                                title: entry.changed.formatted(.list(type: .and)),
                                detail: "Changed \(entry.revision.replacedAt.formatted(date: .abbreviated, time: .shortened))"
                            )
                        }
                    }
                } header: {
                    Text("Earlier versions")
                } footer: {
                    Text("Freepass keeps the last \(ItemRevision.limit) versions of an item.")
                }
                Section {
                    Button("Clear History", role: .destructive) { confirmsClear = true }
                        .frame(maxWidth: .infinity)
                        .confirmationDialog("Clear this item's history?", isPresented: $confirmsClear, titleVisibility: .visible) {
                            Button("Clear History", role: .destructive) { clear() }
                        } message: {
                            Text("The current version stays. Earlier versions can't be brought back.")
                        }
                }
            }
        } else if entries != nil {
            EmptyState(
                emoji: "counterclockwise_arrows_button", title: "No earlier versions",
                message: "When you change this item, the version before it is kept here."
            )
            .frame(maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
        }
    }

    private func load() async {
        guard let item else { return dismiss() }
        let loaded = await store.history(of: item)
        guard !Task.isCancelled else { return }
        entries = loaded
    }

    private func clear() {
        Task {
            if await store.clearHistory(of: itemID) { await load() }
        }
    }
}
