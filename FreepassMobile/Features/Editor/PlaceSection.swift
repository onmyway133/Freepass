//
//  PlaceSection.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct PlaceSection: View {
    @Binding var draft: VaultItem
    @Environment(VaultStore.self) private var store

    var body: some View {
        Section("Where It Goes") {
            LabeledContent("Vault") {
                OptionButton(
                    label: "Vault",
                    options: store.vaults.map { .init(value: $0.id, title: $0.name, emoji: $0.icon.emoji) },
                    selection: vaultID
                )
            }
            LabeledContent("Folder") {
                OptionButton(
                    label: "Folder",
                    options: [.init(value: nil, title: "None")]
                        + store.folders(in: draft.resolvedVaultID).map { .init(value: $0.id, title: $0.name, emoji: "file_folder") },
                    selection: $draft.folderID
                )
            }
            NavigationLink {
                TagsEditor(tags: $draft.tags)
            } label: {
                LabeledContent("Tags", value: draft.tags.isEmpty ? "None" : draft.tags.joined(separator: ", "))
            }
            Toggle("Favorite", isOn: $draft.isFavorite)
        }
    }

    private var vaultID: Binding<Vault.ID> {
        Binding {
            draft.resolvedVaultID
        } set: { id in
            draft.vaultID = id == Vault.defaultID ? nil : id
            if let folder = store.folder(id: draft.folderID), folder.resolvedVaultID != id { draft.folderID = nil }
        }
    }
}
