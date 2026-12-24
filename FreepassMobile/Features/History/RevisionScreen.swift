//
//  RevisionScreen.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct RevisionScreen: View {
    let revision: ItemRevision
    let current: VaultItem
    let onRestored: () -> Void
    @Environment(VaultStore.self) private var store
    @State private var isRestoring = false

    var body: some View {
        let differences = revision.item.differences(from: current)
        Form {
            Section {
                ForEach(differences) { difference in
                    if difference.value.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(difference.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Empty")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    } else {
                        MobileFieldRow(label: difference.label, value: difference.value, style: difference.style)
                    }
                }
            } header: {
                Text("What it was")
            } footer: {
                Text(differences.isEmpty
                     ? "This version is the same as the current one."
                     : "Only what differs from now is shown. Restoring keeps the current version in the history, and leaves the folder, vault, tags, and favorite alone.")
            }
        }
        .navigationTitle(revision.replacedAt.formatted(date: .abbreviated, time: .shortened))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if !differences.isEmpty {
                BottomAction(title: "Restore This Version", isBusy: isRestoring, action: restore)
            }
        }
    }

    private func restore() {
        isRestoring = true
        Task {
            if await store.restore(revision, to: current.id) { onRestored() }
            isRestoring = false
        }
    }
}
