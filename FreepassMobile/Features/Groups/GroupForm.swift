//
//  GroupForm.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SwiftUI

struct GroupForm: View {
    let request: GroupRequest
    let nav: MobileNavigation
    @Environment(VaultStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var tint: Vault.Tint?
    @State private var vaultID = Vault.defaultID
    @State private var isSaving = false

    var body: some View {
        FormSheet(
            title: request.isNew ? request.title : "Edit \(request.title)",
            canConfirm: !trimmed.isEmpty && duplicate == nil && !isSaving,
            onConfirm: save
        ) {
            Section {
                VStack(spacing: 12) {
                    EmojiTile(emoji: request.isFolder ? "file_folder" : "label", color: color, size: 84)
                    Text(request.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            Section {
                TextField("Name", text: $name)
                    .textInputAutocapitalization(request.isFolder ? .words : .never)
                LabeledContent("Color") {
                    OptionButton(label: "Color", options: colors, selection: $tint)
                }
                if request == .newFolder {
                    LabeledContent("Vault") {
                        OptionButton(
                            label: "Vault",
                            options: store.vaults.map { .init(value: $0.id, title: $0.name, emoji: $0.icon.emoji) },
                            selection: $vaultID
                        )
                    }
                }
            } footer: {
                if let duplicate { Text("“\(duplicate)” already exists.") }
            }
        }
        .onAppear(perform: fill)
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var automaticColor: Color {
        if request.isFolder { return .blue }
        return trimmed.isEmpty ? .pink : Chip.automaticColor(forTag: trimmed)
    }

    private var color: Color { tint?.color ?? automaticColor }

    private var colors: [OptionButton<Vault.Tint?>.Option] {
        [.init(value: nil, title: "Automatic", color: automaticColor)]
            + Vault.Tint.allCases.map { .init(value: $0, title: $0.title, color: $0.color) }
    }

    private var duplicate: String? {
        guard !trimmed.isEmpty else { return nil }
        switch request {
        case .newFolder: return otherFolder(than: nil)
        case .folder(let folder): return otherFolder(than: folder.id)
        case .newTag: return store.otherTag(named: trimmed, than: nil)
        case .tag(let tag): return store.otherTag(named: trimmed, than: tag)
        }
    }

    private func otherFolder(than id: Folder.ID?) -> String? {
        store.folders(in: vaultID)
            .first { $0.id != id && $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }?.name
    }

    private func fill() {
        vaultID = nav.vm.vaultID ?? Vault.defaultID
        switch request {
        case .newFolder, .newTag:
            break
        case .folder(let folder):
            name = folder.name
            tint = folder.tint
            vaultID = folder.resolvedVaultID
        case .tag(let tag):
            name = tag
            tint = store.tint(forTag: tag)
        }
    }

    private func save() {
        isSaving = true
        let name = trimmed
        Task {
            switch request {
            case .newFolder:
                var folder = Folder(name: name, tint: tint)
                if vaultID != Vault.defaultID { folder.vaultID = vaultID }
                await store.saveFolder(folder)
            case .folder(var folder):
                folder.name = name
                folder.tint = tint
                await store.saveFolder(folder)
            case .newTag:
                await store.createTag(name, tint: tint)
            case .tag(let tag):
                if await store.updateTag(tag, to: name, tint: tint), tag != name { nav.rename(.tag(tag), to: .tag(name)) }
            }
            dismiss()
        }
    }
}
