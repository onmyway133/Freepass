//
//  HistorySheet.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct HistorySheet: View {
    let itemID: VaultItem.ID
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [VaultStore.HistoryEntry]?
    @State private var selectedID: ItemRevision.ID?
    @State private var confirmsClear = false

    private var item: VaultItem? { store.item(id: itemID) }
    private var selected: VaultStore.HistoryEntry? { entries?.first { $0.id == selectedID } }

    var body: some View {
        VStack(spacing: 0) {
            if let entries, !entries.isEmpty, let item {
                HStack(spacing: 0) {
                    versions(entries)
                        .frame(width: 250)
                    Divider()
                    if let selected {
                        RevisionDetail(revision: selected.revision, current: item)
                            .id(selected.id)
                    }
                }
            } else if entries != nil {
                HistoryEmptyView()
            } else {
                Color.clear
            }
            Divider()
            actionBar
        }
        .frame(width: 720, height: 460)
        .task(id: item) { await load() }
        .overlay(alignment: .bottom) { CopyToast() }
        .confirmationDialog("Clear the history of “\(item?.title ?? "")”?", isPresented: $confirmsClear) {
            Button("Clear History", role: .destructive) { clear() }
        } message: {
            Text("The current version stays. Earlier versions can't be brought back.")
        }
    }

    private func versions(_ entries: [VaultStore.HistoryEntry]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text("Earlier Versions")
                    .font(.headline)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 6)
                ForEach(entries) { entry in
                    RevisionRow(entry: entry, isSelected: entry.id == selectedID) { selectedID = entry.id }
                }
            }
            .padding(12)
        }
    }

    private var actionBar: some View {
        HStack {
            if entries?.isEmpty == false {
                Button("Clear History…") { confirmsClear = true }
                    .buttonStyle(.glass)
            }
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(.glass)
                .keyboardShortcut(.cancelAction)
            if let selected, let item, !selected.revision.item.differences(from: item).isEmpty {
                Button("Restore This Version", systemSymbol: .clockArrowTriangleheadCounterclockwiseRotate90) {
                    restore(selected.revision)
                }
                .buttonStyle(.glassProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(16)
    }

    private func load() async {
        guard let item else { return dismiss() }
        let loaded = await store.history(of: item)
        guard !Task.isCancelled else { return }
        entries = loaded
        if selected == nil { selectedID = loaded.first?.id }
    }

    private func restore(_ revision: ItemRevision) {
        Task {
            if await store.restore(revision, to: itemID) { dismiss() }
        }
    }

    private func clear() {
        Task {
            if await store.clearHistory(of: itemID) { await load() }
        }
    }
}
